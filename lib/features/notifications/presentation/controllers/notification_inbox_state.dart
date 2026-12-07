import 'package:flutter/foundation.dart';

import '../../domain/entities/notification_entity.dart';

enum NotificationStatus {
  initial,
  loading,
  success,
  failure,
}

@immutable
class NotificationInboxState {
  const NotificationInboxState({
    this.status = NotificationStatus.initial,
    this.notifications = const [],
    this.errorMessage,
    this.isMarkingAllRead = false,
  });

  final NotificationStatus status;
  final List<NotificationEntity> notifications;
  final String? errorMessage;
  final bool isMarkingAllRead;

  bool get isLoading => status == NotificationStatus.loading;

  bool get isFailure => status == NotificationStatus.failure;

  bool get hasNotifications => notifications.isNotEmpty;

  int get unreadCount =>
      notifications.where((notification) => !notification.isRead).length;

  NotificationInboxState copyWith({
    NotificationStatus? status,
    List<NotificationEntity>? notifications,
    String? errorMessage,
    bool? isMarkingAllRead,
    bool clearError = false,
  }) {
    return NotificationInboxState(
      status: status ?? this.status,
      notifications: notifications ?? this.notifications,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isMarkingAllRead: isMarkingAllRead ?? this.isMarkingAllRead,
    );
  }
}