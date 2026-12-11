
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/utils/app_dialog.dart';
import 'package:patch_bro/features/notifications/presentation/providers/notifications_providers.dart';

import '../../domain/entities/notification_entity.dart';

class WorkerNotificationRealtimeListener extends ConsumerStatefulWidget {
  const WorkerNotificationRealtimeListener({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<WorkerNotificationRealtimeListener> createState() =>
      _WorkerNotificationRealtimeListenerState();
}

class _WorkerNotificationRealtimeListenerState
    extends ConsumerState<WorkerNotificationRealtimeListener> {
  StreamSubscription<void>? _subscription;

  final Set<String> _knownNotificationIds = {};

  bool _showingDialog = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initialize();
      }
    });
  }

  Future<void> _initialize() async {
    final dataSource = ref.read(notificationRemoteDataSourceProvider);

    try {
      final initialNotifications = await dataSource.getNotifications();

      if (!mounted) return;

      for (final notification in initialNotifications) {
        _knownNotificationIds.add(notification.id);
      }

      _subscription = dataSource.watchNotifications().listen(
        (_) async {
          if (!mounted) return;

          try {
            final notifications = await dataSource.getNotifications();

            if (!mounted) return;

            final newNotifications = notifications
                .where(
                  (notification) =>
                      !_knownNotificationIds.contains(notification.id),
                )
                .toList(growable: false);

            for (final notification in notifications) {
              _knownNotificationIds.add(notification.id);
            }

            for (final notification in newNotifications) {
              if (notification.isJobCancelled) {
                await _showCancellation(notification);
              }
            }
          } catch (_) {
            // Ignore realtime failures.
          }
        },
        onError: (Object error) {
          // Ignore realtime stream errors.
        },
      );
    } catch (_) {
      // Ignore initial notification failures.
    }
  }

  Future<void> _showCancellation(NotificationEntity notification) async {
    if (_showingDialog || !mounted) return;

    _showingDialog = true;

    try {
      await AppDialog.alert(
        context,
        title: notification.title,
        message: notification.message,
        buttonLabel: 'OK',
        icon: Icons.cancel_outlined,
      );
    } finally {
      _showingDialog = false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
