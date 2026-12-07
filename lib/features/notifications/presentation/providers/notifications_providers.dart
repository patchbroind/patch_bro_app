
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/features/auth/presentation/providers/auth_providers.dart';

import '../../data/datasources/notification_remote_data_source.dart';
import '../../data/datasources/notifications_local_data_source.dart';
import '../../data/repository/notification_repository_impl.dart';
import '../../data/repository/notifications_repository_impl.dart';
import '../../domain/repository/notification_repository.dart';
import '../../domain/repository/notifications_repository.dart';
import '../controllers/notification_inbox_controller.dart';
import '../controllers/notification_inbox_state.dart';
import '../controllers/notification_preferences_controller.dart';
import '../controllers/notification_preferences_state.dart';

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
