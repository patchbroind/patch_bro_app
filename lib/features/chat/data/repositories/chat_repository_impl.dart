import 'dart:async';

import 'package:patch_bro/features/chat/data/datasouces/chat_remote_data_source.dart';
import 'package:patch_bro/features/chat/domain/repository/chat_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/chat_conversation.dart';
import '../../domain/entities/chat_message.dart';

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl(this._remoteDataSource);

  final ChatRemoteDataSource _remoteDataSource;

  @override
  Future<ChatConversation?> getConversationByJobId(String jobId) {
    return _remoteDataSource.getConversationByJobId(jobId);
  }

  @override
  Future<List<ChatMessage>> getMessages({
    required String conversationId,
    int limit = 30,
    DateTime? before,
  }) {
    return _remoteDataSource.getMessages(
      conversationId: conversationId,
      limit: limit,
      before: before,
    );
  }

  @override
  Future<ChatMessage> sendTextMessage({
    required String conversationId,
    required String senderId,
    required String message,
  }) {
    return _remoteDataSource.sendTextMessage(
      conversationId: conversationId,
      senderId: senderId,
      message: message,
    );
  }

  @override
  Stream<ChatMessage> watchMessages(String conversationId) {
    late final RealtimeChannel channel;
    late final StreamController<ChatMessage> controller;

    controller = StreamController<ChatMessage>(
      onListen: () {
        channel = _remoteDataSource.subscribeToMessages(
          conversationId: conversationId,
          onMessage: (message) {
            if (!controller.isClosed) {
              controller.add(message);
            }
          },
        );
      },
      onCancel: () async {
        await _remoteDataSource.unsubscribe(channel);
      },
    );

    return controller.stream;
  }

  @override
  Future<int> markMessagesAsRead(String conversationId) {
    return _remoteDataSource.markMessagesAsRead(conversationId);
  }

  @override
  Stream<ChatConversation> watchConversation(String conversationId) {
    late final RealtimeChannel channel;
    late final StreamController<ChatConversation> controller;

    controller = StreamController<ChatConversation>(
      onListen: () {
        channel = _remoteDataSource.subscribeToConversation(
          conversationId: conversationId,
          onUpdate: (conversation) {
            if (!controller.isClosed) {
              controller.add(conversation);
            }
          },
        );
      },
      onCancel: () async {
        await _remoteDataSource.unsubscribe(channel);
      },
    );

    return controller.stream;
  }

  @override
  Future<ChatMessage> sendVoiceMessage({
    required String conversationId,
    required String senderId,
    required String filePath,
    required int durationMs,
  }) {
    return _remoteDataSource.sendVoiceMessage(
      conversationId: conversationId,
      senderId: senderId,
      filePath: filePath,
      durationMs: durationMs,
    );
  }

  @override
  Future<String> getVoiceMessageUrl(String storagePath) {
    return _remoteDataSource.getVoiceMessageUrl(storagePath);
  }
}
