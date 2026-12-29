
enum ChatMessageType {
  text,
  voice;

  static ChatMessageType fromValue(String value) {
    return ChatMessageType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => ChatMessageType.text,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.type,
    required this.createdAt,
    this.messageText,
    this.voiceStoragePath,
    this.voiceDurationMs,
    this.readAt,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final ChatMessageType type;
  final String? messageText;
  final String? voiceStoragePath;
  final int? voiceDurationMs;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isTextMessage => type == ChatMessageType.text;

  bool get isVoiceMessage => type == ChatMessageType.voice;

  bool get isRead => readAt != null;

  bool get isUnread => readAt == null;

  bool isSentBy(String userId) => senderId == userId;

  Duration? get voiceDuration {
    if (voiceDurationMs == null) return null;
    return Duration(milliseconds: voiceDurationMs!);
  }
}
