import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/core/errors/app_error_message.dart';
import 'package:patch_bro/features/auth/presentation/providers/auth_providers.dart';
import 'package:patch_bro/features/worker/invitations/domain/entities/invitation_response_action.dart';
import 'package:patch_bro/features/worker/invitations/presentation/controllers/worker_invitations_state.dart';
import 'package:patch_bro/features/worker/profile/presentation/providers/worker_profile_providers.dart';
import 'package:patch_bro/features/shared/invitations/domain/entities/realtime_sync_event.dart';

import '../../domain/repository/worker_invitations_repository.dart';
import '../providers/worker_invitations_providers.dart';

class WorkerInvitationsController extends Notifier<WorkerInvitationsState> {
  late final WorkerInvitationsRepository _repository;

  StreamSubscription<RealtimeSyncEvent>? _subscription;

  Timer? _eventTimer;
  Timer? _reconnectTimer;

  Future<void>? _activeFetch;

  bool _fetchQueued = false;
  bool _disposed = false;
  bool _initialized = false;

  int _fetchGeneration = 0;
  int _reconnectAttempts = 0;

  String? _workerId;
  String? _workerProfileId;

  static const String _realtimeErrorMessage =
      'Live updates are temporarily unavailable. '
      'Please refresh your invitations or try again later.';

  static const String _reconnectFailedMessage =
      'Unable to restore live updates. '
      'Your invitations can still be refreshed manually.';

  @override
  WorkerInvitationsState build() {
    _repository = ref.read(workerInvitationsRepositoryProvider);

    _workerId = ref.read(currentUserProvider)?.id;

    ref.listen(currentUserProvider, (previous, next) {
      if (previous?.id == next?.id) return;

      _workerId = next?.id;
      _workerProfileId = null;

      _reconnectAttempts = 0;
      _initialized = false;
      _fetchGeneration++;

      _eventTimer?.cancel();
      _reconnectTimer?.cancel();

      _subscription?.cancel();
      _subscription = null;

      state = const WorkerInvitationsState();

      if (next != null) {
        initialize();
      }
    });

    ref.onDispose(() {
      _disposed = true;

      _eventTimer?.cancel();
      _reconnectTimer?.cancel();

      _subscription?.cancel();
      _subscription = null;
    });

    return const WorkerInvitationsState();
  }

   // INITIALIZE
 
  Future<void> initialize() async {
    if (_disposed || _initialized) return;

    if (_workerId == null) {
      _workerId = ref.read(currentUserProvider)?.id;

      if (_workerId == null) return;
    }

    final initializingWorkerId = _workerId!;

    _initialized = true;

    if (state.invitations.isEmpty) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    try {
      final profile = await ref.read(workerProfileRepositoryProvider).getCurrentProfile();

      if (_disposed || initializingWorkerId != ref.read(currentUserProvider)?.id) {
        return;
      }

      final profileId = profile?.id.trim() ?? '';

      if (profileId.isEmpty) {
        _initialized = false;

        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'Your worker profile could not be loaded. '
              'Please try again.',
        );

        return;
      }

      _workerProfileId = profileId;
    } catch (error) {
      if (_disposed) return;

      _initialized = false;

      state = state.copyWith(isLoading: false, errorMessage: AppErrorMessage.from(error));

      return;
    }

    if (_disposed) return;

    // Cancel any previous subscription before creating a new one.
    await _subscription?.cancel();

    if (_disposed) return;

    try {
      _subscription = _repository
          .watchInvitations(workerProfileId: _workerProfileId!)
          .listen(
            (event) {
              if (_disposed) return;

              if (event.isConnected) {
                _reconnectAttempts = 0;
                _reconnectTimer?.cancel();
                _reconnectTimer = null;

                // Realtime is working again.
                state = state.copyWith(clearError: true);

                _scheduleRefresh();
              } else if (event.eventType != null) {
                // Invitation data changed.
                _scheduleRefresh();
              } else if (event.error != null) {
                _handleRealtimeFailure(isRecoverable: event.isRecoverable);
              } else {
                _handleRealtimeFailure(isRecoverable: true);
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              if (_disposed) return;

              // Never display raw realtime exception text.
              _handleRealtimeFailure(isRecoverable: true);
            },
            onDone: () {
              if (_disposed) return;

              _initialized = false;

              _handleRealtimeFailure(isRecoverable: true);
            },
            cancelOnError: false,
          );
    } catch (error) {
      if (_disposed) return;

      _initialized = false;

      _handleRealtimeFailure(isRecoverable: true);
    }

    // Always load invitations independently of realtime.
    await load();
  }

   // REALTIME ERROR HANDLING
 
  void _handleRealtimeFailure({required bool isRecoverable}) {
    if (_disposed) return;

    // Preserve existing invitation data when realtime fails.
    if (state.invitations.isEmpty) {
      state = state.copyWith(isLoading: false, errorMessage: _realtimeErrorMessage);
    } else {
      state = state.copyWith(clearError: true);
    }

    if (isRecoverable) {
      _scheduleReconnect();
    } else {
      // Do not repeatedly retry a known non-recoverable error.
      _initialized = false;

      _reconnectTimer?.cancel();
      _reconnectTimer = null;

      _subscription?.cancel();
      _subscription = null;
    }
  }

   // LOAD INVITATIONS
 
  Future<void> load() async {
    if (_disposed) return;

    if (_workerProfileId == null) {
      await initialize();

      if (_workerProfileId == null || _disposed) return;
    }

    // Prevent simultaneous API requests.
    if (_activeFetch != null) {
      _fetchQueued = true;
      await _activeFetch;
      return;
    }

    final fetch = _fetchLatest();

    _activeFetch = fetch;

    try {
      await fetch;
    } finally {
      _activeFetch = null;
    }

    // Execute one queued refresh if realtime events arrived
    // while the previous request was running.
    if (_fetchQueued && !_disposed) {
      _fetchQueued = false;
      await load();
    }
  }

  Future<void> _fetchLatest() async {
    final generation = ++_fetchGeneration;

    state = state.copyWith(isLoading: state.invitations.isEmpty, clearError: true);

    try {
      final invitations = await _repository.getInvitations();

      if (_disposed || generation != _fetchGeneration) return;

      state = state.copyWith(
        isLoading: false,
        invitations: List.unmodifiable(invitations),
        clearError: true,
      );
    } catch (error) {
      if (_disposed || generation != _fetchGeneration) return;

      state = state.copyWith(isLoading: false, errorMessage: AppErrorMessage.from(error));
    }
  }

   // AUTOMATIC REFRESH
 
  void _scheduleRefresh() {
    if (_disposed) return;

    _eventTimer?.cancel();

    _eventTimer = Timer(const Duration(milliseconds: 250), () {
      if (!_disposed) {
        load();
      }
    });
  }

   // AUTOMATIC REALTIME RECONNECTION
 
  void _scheduleReconnect() {
    const maxAttempts = 5;

    if (_disposed || _workerProfileId == null || _reconnectTimer?.isActive == true) {
      return;
    }

    if (_reconnectAttempts >= maxAttempts) {
      _initialized = false;

      if (state.invitations.isEmpty) {
        state = state.copyWith(isLoading: false, errorMessage: _reconnectFailedMessage);
      }

      return;
    }

    // Exponential backoff:
    // 1, 2, 4, 8, 16 seconds.
    final delaySeconds = 1 << _reconnectAttempts;

    _reconnectAttempts++;

    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () async {
      if (_disposed) return;

      await _subscription?.cancel();
      _subscription = null;

      _initialized = false;

      if (!_disposed) {
        await initialize();
      }
    });
  }

   // MANUAL RETRY
 
  Future<void> retry() async {
    if (_disposed) return;

    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    _eventTimer?.cancel();
    _eventTimer = null;

    _reconnectAttempts = 0;

    await _subscription?.cancel();
    _subscription = null;

    _initialized = false;

    // If the profile is already loaded, reconnect and refresh.
    // Otherwise initialize() will fetch it again.
    await initialize();
  }

   // ACCEPT INVITATION

  Future<void> accept(String invitationId) {
    return _respond(invitationId, InvitationResponseAction.accept);
  }

   // REJECT INVITATION
 
  Future<void> reject(String invitationId) {
    return _respond(invitationId, InvitationResponseAction.decline);
  }

   // RESPOND TO INVITATION
 
  Future<void> _respond(String invitationId, InvitationResponseAction action) async {
    if (_disposed || state.isRespondingToInvitation) return;

    state = state.copyWith(
      respondingInvitationId: invitationId,
      respondingAction: action,
      clearError: true,
    );

    try {
      if (action == InvitationResponseAction.accept) {
        await _repository.acceptInvitation(invitationId);
      } else {
        await _repository.rejectInvitation(invitationId);
      }

      if (_disposed) return;

      await load();
    } catch (error) {
      if (_disposed) return;

      state = state.copyWith(errorMessage: AppErrorMessage.from(error));

      rethrow;
    } finally {
      if (!_disposed) {
        state = state.copyWith(clearResponding: true);
      }
    }
  }
}
