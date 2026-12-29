
import '../../domain/entities/chat_conversation.dart';
import '../../domain/entities/chat_message.dart';

class ChatState {
  const ChatState({
    this.conversation,
    this.messages = const [],
    this.isLoadingConversation = false,
    this.isLoadingMessages = false,
    this.isSendingMessage = false,
    this.isRecordingVoiceMessage = false,
    this.hasMoreMessages = true,
    this.errorMessage,
  });

  final ChatConversation? conversation;
  final List<ChatMessage> messages;

  final bool isLoadingConversation;
  final bool isLoadingMessages;
  final bool isSendingMessage;
  final bool isRecordingVoiceMessage;
  final bool hasMoreMessages;

  final String? errorMessage;

  ChatState copyWith({
    ChatConversation? conversation,
    List<ChatMessage>? messages,
    bool? isLoadingConversation,
    bool? isLoadingMessages,
    bool? isSendingMessage,
    bool? isRecordingVoiceMessage,
    bool? hasMoreMessages,
    String? errorMessage,
    bool clearConversation = false,
    bool clearError = false,
  }) {
    return ChatState(
      conversation: clearConversation
          ? null
          : conversation ?? this.conversation,
      messages: messages ?? this.messages,
      isLoadingConversation:
          isLoadingConversation ?? this.isLoadingConversation,
      isLoadingMessages:
          isLoadingMessages ?? this.isLoadingMessages,
      isSendingMessage:
          isSendingMessage ?? this.isSendingMessage,
      isRecordingVoiceMessage:
          isRecordingVoiceMessage ?? this.isRecordingVoiceMessage,
      hasMoreMessages: hasMoreMessages ?? this.hasMoreMessages,
      errorMessage:
          clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
