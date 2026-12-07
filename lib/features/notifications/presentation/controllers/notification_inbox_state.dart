import 'package:flutter/foundation.dart';

import '../../domain/entities/notification_entity.dart';

enum NotificationInboxStatus {
  initial,
  loading,
  success,
  failure,
}

@immutable
class NotificationInboxState {
  const NotificationInboxState({
    this.status = NotificationInboxStatus.initial,
    this.notifications = const [],
    this.errorMessage,
    this.isMarkingAllRead = false,
  });

  final NotificationInboxStatus status;
  final List<NotificationEntity> notifications;
  final String? errorMessage;
  final bool isMarkingAllRead;

  bool get isLoading => status == NotificationInboxStatus.loading;

  bool get isFailure => status == NotificationInboxStatus.failure;

  bool get hasNotifications => notifications.isNotEmpty;

  int get unreadCount =>
      notifications.where((notification) => !notification.isRead).length;

  NotificationInboxState copyWith({
    NotificationInboxStatus? status,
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