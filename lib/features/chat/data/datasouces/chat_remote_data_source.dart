import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_conversation_model.dart';
import '../models/chat_message_model.dart';

class ChatRemoteDataSource {
  ChatRemoteDataSource(this._supabase);

  final SupabaseClient _supabase;

  static const String _conversationsTable = 'job_conversations';
  static const String _messagesTable = 'job_messages';

  /// Fetches the active conversation associated with a job.
  ///
  /// RLS controls which participants can access this record.
  Future<ChatConversationModel?> getConversationByJobId(String jobId) async {
    final response = await _supabase
        .from(_conversationsTable)
        .select()
        .eq('job_id', jobId)
        .eq('status', 'active')
        .maybeSingle();

    if (response == null) return null;

    return ChatConversationModel.fromJson(response);
  }

  /// Fetches messages in chronological order.
  Future<List<ChatMessageModel>> getMessages({
    required String conversationId,
    int limit = 30,
    DateTime? before,
  }) async {
    var query = _supabase.from(_messagesTable).select().eq('conversation_id', conversationId);

    if (before != null) {
      query = query.lt('created_at', before.toUtc().toIso8601String());
    }

    final response = await query.order('created_at', ascending: false).limit(limit);

    return response.map(ChatMessageModel.fromJson).toList().reversed.toList();
  }

  /// Sends a text message.
  Future<ChatMessageModel> sendTextMessage({
    required String conversationId,
    required String senderId,
    required String message,
  }) async {
    final response = await _supabase
        .from(_messagesTable)
        .insert({
          'conversation_id': conversationId,
          'sender_id': senderId,
          'message_type': 'text',
          'message_text': message.trim(),
        })
        .select()
        .single();

    return ChatMessageModel.fromJson(response);
  }

  /// Listens for new messages in a conversation.
  RealtimeChannel subscribeToMessages({
    required String conversationId,
    required void Function(ChatMessageModel message) onMessage,
  }) {
    final channel = _supabase.channel('job-chat-$conversationId');

    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: _messagesTable,
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'conversation_id',
        value: conversationId,
      ),
      callback: (payload) {
        final message = ChatMessageModel.fromJson(payload.newRecord);

        onMessage(message);
      },
    );

    channel.subscribe();

    return channel;
  }

  /// Marks received messages as read.
  Future<int> markMessagesAsRead(String conversationId) async {
    final response = await _supabase.rpc(
      'mark_job_messages_read',
      params: {'p_conversation_id': conversationId},
    );

    return (response as num).toInt();
  }

  /// Removes a Realtime subscription.
  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _supabase.removeChannel(channel);
  }

  /// Listens for conversation lifecycle changes.
  RealtimeChannel subscribeToConversation({
    required String conversationId,
    required void Function(ChatConversationModel conversation) onUpdate,
  }) {
    final channel = _supabase.channel('job-chat-conversation-$conversationId');

    channel.onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public',
      table: _conversationsTable,
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'id',
        value: conversationId,
      ),
      callback: (payload) {
        onUpdate(ChatConversationModel.fromJson(payload.newRecord));
      },
    );

    channel.subscribe();

    return channel;
  }


  /// Uploads a voice message and creates its database record.
  Future<ChatMessageModel> sendVoiceMessage({
    required String conversationId,
    required String senderId,
    required String filePath,
    required int durationMs,
  }) async {
    final file = File(filePath);

    if (!await file.exists()) {
      throw Exception('Voice recording file was not found.');
    }

    if (durationMs <= 0) {
      throw Exception('Voice recording duration is invalid.');
    }

    final fileName = file.uri.pathSegments.last;
    final storagePath = '$conversationId/$fileName';

    try {
      await _supabase.storage
          .from('job-chat-voice')
          .upload(
            storagePath,
            file,
            fileOptions: const FileOptions(
              contentType: 'audio/mp4',
              upsert: false,
            ),
          );

      final response = await _supabase
          .from(_messagesTable)
          .insert({
            'conversation_id': conversationId,
            'sender_id': senderId,
            'message_type': 'voice',
            'voice_storage_path': storagePath,
            'voice_duration_ms': durationMs,
          })
          .select()
          .single();

      return ChatMessageModel.fromJson(response);
    } catch (error) {
      // Avoid leaving an orphaned voice file if message insertion fails.
      try {
        await _supabase.storage
            .from('job-chat-voice')
            .remove([storagePath]);
      } catch (_) {
        // Preserve the original upload/database error.
      }

      rethrow;
    }
  }

  /// Creates a short-lived URL for playing a private voice message.
  Future<String> getVoiceMessageUrl(String storagePath) async {
    return _supabase.storage
        .from('job-chat-voice')
        .createSignedUrl(storagePath, 3600);
  }
}
