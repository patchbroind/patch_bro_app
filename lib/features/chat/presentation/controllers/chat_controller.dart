
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/features/chat/domain/entities/chat_conversation.dart';
import 'package:patch_bro/features/chat/domain/repository/chat_repository.dart';

import '../../domain/entities/chat_message.dart';
import '../providers/chat_providers.dart';
import 'chat_state.dart';

final chatControllerProvider =
    NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);

class ChatController extends Notifier<ChatState> {
  late ChatRepository _repository;

  StreamSubscription<ChatMessage>? _messageSubscription;
  StreamSubscription<ChatConversation>? _conversationSubscription;

  static const int _pageSize = 30;

  @override
  ChatState build() {
    _repository = ref.watch(chatRepositoryProvider);

    ref.onDispose(() {
      _messageSubscription?.cancel();
      _conversationSubscription?.cancel();
    });

    return const ChatState();
  }

  Future<void> loadConversation(String jobId) async {
    state = state.copyWith(
      isLoadingConversation: true,
      clearError: true,
    );

    try {
      final conversation =
          await _repository.getConversationByJobId(jobId);

      if (conversation == null || !conversation.isActive) {
        state = state.copyWith(
          isLoadingConversation: false,
          clearConversation: true,
          messages: [],
        );
        return;
      }

      state = state.copyWith(
        conversation: conversation,
        isLoadingConversation: false,
      );

      await loadMessages();

      _subscribeToMessages(conversation.id);
      _subscribeToConversation(conversation.id);
    } catch (error) {
      state = state.copyWith(
        isLoadingConversation: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> loadMessages() async {
    final conversation = state.conversation;

    if (conversation == null || state.isLoadingMessages) return;

    state = state.copyWith(isLoadingMessages: true);

    try {
      final messages = await _repository.getMessages(
        conversationId: conversation.id,
        limit: _pageSize,
      );

      state = state.copyWith(
        messages: messages,
        isLoadingMessages: false,
        hasMoreMessages: messages.length == _pageSize,
      );

      await _repository.markMessagesAsRead(conversation.id);
    } catch (error) {
      state = state.copyWith(
        isLoadingMessages: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> loadOlderMessages() async {
    final conversation = state.conversation;

    if (conversation == null ||
        state.isLoadingMessages ||
        !state.hasMoreMessages ||
        state.messages.isEmpty) {
      return;
    }

    state = state.copyWith(isLoadingMessages: true);

    try {
      final olderMessages = await _repository.getMessages(
        conversationId: conversation.id,
        limit: _pageSize,
        before: state.messages.first.createdAt,
      );

      state = state.copyWith(
        messages: [...olderMessages, ...state.messages],
        isLoadingMessages: false,
        hasMoreMessages: olderMessages.length == _pageSize,
      );
    } catch (error) {
      state = state.copyWith(
        isLoadingMessages: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> sendTextMessage(String text) async {
    final conversation = state.conversation;
    final senderId = ref.read(chatCurrentUserIdProvider);

    final message = text.trim();

    if (conversation == null ||
        senderId == null ||
        message.isEmpty ||
        !conversation.isActive ||
        state.isSendingMessage) {
      return;
    }

    state = state.copyWith(
      isSendingMessage: true,
      clearError: true,
    );

    try {
      final sentMessage = await _repository.sendTextMessage(
        conversationId: conversation.id,
        senderId: senderId,
        message: message,
      );

      _addMessageIfMissing(sentMessage);

      state = state.copyWith(isSendingMessage: false);
    } catch (error) {
      state = state.copyWith(
        isSendingMessage: false,
        errorMessage: error.toString(),
      );
    }
  }

  // --------------------------------------------------
  // Voice message recording
  // --------------------------------------------------

  Future<void> startVoiceRecording() async {
    final conversation = state.conversation;

    if (conversation == null ||
        !conversation.isActive ||
        state.isRecordingVoiceMessage ||
        state.isSendingMessage) {
      return;
    }

    try {
      state = state.copyWith(clearError: true);

      final recorder = ref.read(chatVoiceRecorderProvider);

      await recorder.startRecording(conversation.id);

      state = state.copyWith(
        isRecordingVoiceMessage: true,
      );
    } catch (error) {
      state = state.copyWith(
        isRecordingVoiceMessage: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> stopAndSendVoiceMessage() async {
    final conversation = state.conversation;
    final senderId = ref.read(chatCurrentUserIdProvider);

    if (conversation == null ||
        senderId == null ||
        !conversation.isActive ||
        !state.isRecordingVoiceMessage ||
        state.isSendingMessage) {
      return;
    }

    try {
      final recorder = ref.read(chatVoiceRecorderProvider);

      final recording = await recorder.stopRecording();

      state = state.copyWith(
        isRecordingVoiceMessage: false,
      );

      if (recording == null) {
        state = state.copyWith(
          errorMessage: 'Voice recording is empty.',
        );
        return;
      }

      state = state.copyWith(
        isSendingMessage: true,
        clearError: true,
      );

      try {
        final sentMessage = await _repository.sendVoiceMessage(
          conversationId: conversation.id,
          senderId: senderId,
          filePath: recording.path,
          durationMs: recording.durationMs,
        );

        _addMessageIfMissing(sentMessage);

        // Delete the temporary recording after successful upload.
        final file = File(recording.path);

        if (await file.exists()) {
          await file.delete();
        }
      } finally {
        state = state.copyWith(isSendingMessage: false);
      }
    } catch (error) {
      state = state.copyWith(
        isRecordingVoiceMessage: false,
        isSendingMessage: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> cancelVoiceRecording() async {
    try {
      final recorder = ref.read(chatVoiceRecorderProvider);

      await recorder.cancelRecording();

      state = state.copyWith(
        isRecordingVoiceMessage: false,
      );
    } catch (error) {
      state = state.copyWith(
        isRecordingVoiceMessage: false,
        errorMessage: error.toString(),
      );
    }
  }

  // --------------------------------------------------
  // Realtime subscriptions
  // --------------------------------------------------

  void _subscribeToMessages(String conversationId) {
    _messageSubscription?.cancel();

    _messageSubscription =
        _repository.watchMessages(conversationId).listen(
      (message) {
        _addMessageIfMissing(message);

        final currentUserId = ref.read(chatCurrentUserIdProvider);

        if (currentUserId != null &&
            message.senderId != currentUserId) {
          _repository.markMessagesAsRead(conversationId);
        }
      },
      onError: (Object error) {
        state = state.copyWith(
          errorMessage: error.toString(),
        );
      },
    );
  }

  void _subscribeToConversation(String conversationId) {
    _conversationSubscription?.cancel();

    _conversationSubscription =
        _repository.watchConversation(conversationId).listen(
      (conversation) {
        if (!conversation.isActive) {
          clearChat();
          return;
        }

        state = state.copyWith(conversation: conversation);
      },
      onError: (Object error) {
        state = state.copyWith(
          errorMessage: error.toString(),
        );
      },
    );
  }

  void _addMessageIfMissing(ChatMessage message) {
    final alreadyExists = state.messages.any(
      (item) => item.id == message.id,
    );

    if (alreadyExists) return;

    final updatedMessages = [...state.messages, message]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    state = state.copyWith(messages: updatedMessages);
  }

  void clearChat() {
    _messageSubscription?.cancel();
    _conversationSubscription?.cancel();

    _messageSubscription = null;
    _conversationSubscription = null;

    state = const ChatState();
  }
}
