
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/features/auth/presentation/providers/auth_providers.dart';

import '../../data/datasources/notification_remote_data_source.dart';
import '../../data/datasources/notifications_local_data_source.dart';
import '../../data/datasources/worker_notifications_remote_data_source.dart';
import '../../data/repository/notification_repository_impl.dart';
import '../../data/repository/notifications_repository_impl.dart';
import '../../data/repository/worker_notifications_repository_impl.dart';
import '../../domain/repository/notification_repository.dart';
import '../../domain/repository/notifications_repository.dart';
import '../../domain/repository/worker_notifications_repository.dart';
import '../controllers/notification_inbox_controller.dart';
import '../controllers/notification_inbox_state.dart';
import '../controllers/notification_preferences_controller.dart';
import '../controllers/notification_preferences_state.dart';
import '../controllers/worker_notifications_controller.dart';
import '../controllers/worker_notifications_state.dart';

// ============================================================
// NOTIFICATION PREFERENCES
// ============================================================

final notificationsDataSourceProvider =
    Provider<NotificationsLocalDataSource>((ref) {
  return NotificationsLocalDataSource(
    ref.read(supabaseClientProvider),
  );
});

final notificationsRepositoryProvider =
    Provider<NotificationsRepository>((ref) {
  return NotificationsRepositoryImpl(
    ref.read(notificationsDataSourceProvider),
  );
});

final notificationsControllerProvider = NotifierProvider<
    NotificationPreferencesController,
    NotificationPreferencesState>(
  NotificationPreferencesController.new,
);

// ============================================================
// SHARED NOTIFICATION INBOX
// ============================================================

final notificationRemoteDataSourceProvider =
    Provider<NotificationRemoteDataSource>((ref) {
  return NotificationRemoteDataSource(
    ref.read(supabaseClientProvider),
  );
});

final notificationRepositoryProvider =
    Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl(
    ref.read(notificationRemoteDataSourceProvider),
  );
});

final notificationInboxControllerProvider = NotifierProvider<
    NotificationInboxController,
    NotificationInboxState>(
  NotificationInboxController.new,
);

// ============================================================
// LEGACY WORKER NOTIFICATIONS
// ============================================================

// Keep these temporarily because the worker home screen and
// WorkerNotificationRealtimeListener may still depend on them.
// We will remove them after migrating those references.

final workerNotificationsRemoteDataSourceProvider =
    Provider<WorkerNotificationsRemoteDataSource>((ref) {
  return WorkerNotificationsRemoteDataSource(
    ref.read(supabaseClientProvider),
  );
});

final workerNotificationsRepositoryProvider =
    Provider<WorkerNotificationsRepository>((ref) {
  return WorkerNotificationsRepositoryImpl(
    ref.read(workerNotificationsRemoteDataSourceProvider),
  );
});

final workerNotificationsControllerProvider = NotifierProvider<
    WorkerNotificationsController,
    WorkerNotificationsState>(
  WorkerNotificationsController.new,
);
