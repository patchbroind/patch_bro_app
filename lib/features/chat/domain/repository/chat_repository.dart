import '../entities/chat_conversation.dart';
import '../entities/chat_message.dart';

abstract class ChatRepository {
  Future<ChatConversation?> getConversationByJobId(String jobId);

  Future<List<ChatMessage>> getMessages({
    required String conversationId,
    int limit,
    DateTime? before,
  });

  Future<ChatMessage> sendTextMessage({
    required String conversationId,
    required String senderId,
    required String message,
  });

  Stream<ChatMessage> watchMessages(String conversationId);

  Future<int> markMessagesAsRead(String conversationId);

  Stream<ChatConversation> watchConversation(String conversationId);

  Future<ChatMessage> sendVoiceMessage({
    required String conversationId,
    required String senderId,
    required String filePath,
    required int durationMs,
  });

  Future<String> getVoiceMessageUrl(String storagePath);
}
