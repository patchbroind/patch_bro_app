
import '../../domain/entities/chat_message.dart';

class ChatMessageModel extends ChatMessage {
  const ChatMessageModel({
    required super.id,
    required super.conversationId,
    required super.senderId,
    required super.type,
    required super.createdAt,
    super.messageText,
    super.voiceStoragePath,
    super.voiceDurationMs,
    super.readAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: json['sender_id'] as String,
      type: ChatMessageType.fromValue(
        json['message_type'] as String,
      ),
      messageText: json['message_text'] as String?,
      voiceStoragePath: json['voice_storage_path'] as String?,
      voiceDurationMs: json['voice_duration_ms'] as int?,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      readAt: json['read_at'] == null
          ? null
          : DateTime.parse(json['read_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'sender_id': senderId,
      'message_type': type.name,
      'message_text': messageText,
      'voice_storage_path': voiceStoragePath,
      'voice_duration_ms': voiceDurationMs,
      'created_at': createdAt.toUtc().toIso8601String(),
      'read_at': readAt?.toUtc().toIso8601String(),
    };
  }
}
