import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/core/errors/app_error_message.dart';
import 'package:patch_bro/features/notifications/presentation/controllers/notification_inbox_state.dart';

import '../../domain/entities/notification_entity.dart';
import '../../domain/repository/notification_repository.dart';
import '../providers/notifications_providers.dart';

class NotificationInboxController extends Notifier<NotificationInboxState> {
  late final NotificationRepository _repository;

  StreamSubscription<void>? _subscription;

  bool _isInitialized = false;
  int _loadRequestId = 0;

  @override
  NotificationInboxState build() {
    _repository = ref.read(notificationRepositoryProvider);

    ref.onDispose(() {
      _subscription?.cancel();
    });

    return const NotificationInboxState();
  }

  /// Loads notifications and starts the realtime listener.
  ///
  /// Safe to call from both the home page and inbox page.
  Future<void> initialize() async {
    if (_isInitialized) return;

    _isInitialized = true;

    await load();

    try {
      _subscription = _repository.watchNotifications().listen(
        (_) {
          load(silent: true);
        },
        onError: (Object error) {
          state = state.copyWith(
            errorMessage: AppErrorMessage.from(error),
          );
        },
      );
    } catch (error) {
      state = state.copyWith(
        errorMessage: AppErrorMessage.from(error),
      );
    }
  }

  Future<void> load({bool silent = false}) async {
    final requestId = ++_loadRequestId;

    if (!silent) {
      state = state.copyWith(
        status: NotificationInboxStatus.loading,
        clearError: true,
      );
    }

    try {
      final notifications = await _repository.getNotifications();

      // Ignore an older request if a newer request has started.
      if (requestId != _loadRequestId) return;

      state = state.copyWith(
        status: NotificationInboxStatus.success,
        notifications: List.unmodifiable(notifications),
        clearError: true,
      );
    } catch (error) {
      if (requestId != _loadRequestId) return;

      state = state.copyWith(
        status: NotificationInboxStatus.failure,
        errorMessage: AppErrorMessage.from(error),
      );
    }
  }

  Future<void> markAsRead(String notificationId) async {
    final notification = state.notifications
        .where((item) => item.id == notificationId)
        .firstOrNull;

    if (notification == null || notification.isRead) return;

    await _repository.markAsRead(notificationId);

    final updated = state.notifications.map((item) {
      if (item.id != notificationId) return item;

      return NotificationEntity(
        id: item.id,
        type: item.type,
        title: item.title,
        message: item.message,
        data: item.data,
        createdAt: item.createdAt,
        readAt: DateTime.now(),
      );
    }).toList(growable: false);

    state = state.copyWith(
      notifications: List.unmodifiable(updated),
    );
  }

  Future<void> markAllAsRead() async {
    if (state.unreadCount == 0 || state.isMarkingAllRead) return;

    state = state.copyWith(isMarkingAllRead: true);

    try {
      await _repository.markAllAsRead();

      final now = DateTime.now();

      final updated = state.notifications.map((item) {
        if (item.isRead) return item;

        return NotificationEntity(
          id: item.id,
          type: item.type,
          title: item.title,
          message: item.message,
          data: item.data,
          createdAt: item.createdAt,
          readAt: now,
        );
      }).toList(growable: false);

      state = state.copyWith(
        notifications: List.unmodifiable(updated),
        isMarkingAllRead: false,
      );
    } catch (error) {
      state = state.copyWith(
        isMarkingAllRead: false,
        errorMessage: AppErrorMessage.from(error),
      );

      rethrow;
    }
  }
}