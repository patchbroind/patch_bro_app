
import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/notification_entity.dart';

class NotificationRemoteDataSource {
  NotificationRemoteDataSource(this._supabase);

  final SupabaseClient _supabase;

  String get _currentUserId {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw const AuthException('No authenticated user found.');
    }

    return user.id;
  }

  Future<List<NotificationEntity>> getNotifications() async {
    final userId = _currentUserId;

    final response = await _supabase
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return response.map((item) {
      final map = Map<String, dynamic>.from(item);

      return NotificationEntity(
        id: map['id']?.toString() ?? '',
        type: map['type']?.toString() ?? '',
        title: map['title']?.toString() ?? '',
        message: map['message']?.toString() ?? '',
        data: map['data'] is Map
            ? Map<String, dynamic>.from(map['data'] as Map)
            : const {},
        createdAt: DateTime.tryParse(
              map['created_at']?.toString() ?? '',
            )?.toLocal() ??
            DateTime.now(),
        readAt: map['read_at'] == null
            ? null
            : DateTime.tryParse(
                map['read_at'].toString(),
              )?.toLocal(),
      );
    }).toList(growable: false);
  }

  Future<void> markAsRead(String notificationId) async {
    final userId = _currentUserId;

    await _supabase
        .from('notifications')
        .update({
          'read_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', notificationId)
        .eq('user_id', userId);
  }

  Future<void> markAllAsRead() async {
    final userId = _currentUserId;

    await _supabase
        .from('notifications')
        .update({
          'read_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('user_id', userId)
        .isFilter('read_at', null);
  }

  Stream<void> watchNotifications() {
    final userId = _currentUserId;

    final controller = StreamController<void>.broadcast();

    final channel = _supabase.channel(
      'notifications-$userId',
    );

    channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'notifications',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'user_id',
        value: userId,
      ),
      callback: (_) {
        if (!controller.isClosed) {
          controller.add(null);
        }
      },
    );

    channel.subscribe();

    controller.onCancel = () async {
      await _supabase.removeChannel(channel);
    };

    return controller.stream;
  }
}
