
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/chat_message.dart';
import '../controllers/chat_controller.dart';
import 'chat_text_message_bubble.dart';
import 'chat_voice_message_bubble.dart';

class ChatMessageList extends ConsumerStatefulWidget {
  const ChatMessageList({
    super.key,
    required this.currentUserId,
  });

  final String currentUserId;

  @override
  ConsumerState<ChatMessageList> createState() =>
      _ChatMessageListState();
}

class _ChatMessageListState
    extends ConsumerState<ChatMessageList> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;

    if (_scrollController.position.pixels <= 100) {
      ref
          .read(chatControllerProvider.notifier)
          .loadOlderMessages();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatControllerProvider);
    final messages = chatState.messages;

    if (chatState.isLoadingMessages && messages.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (messages.isEmpty) {
      return const Center(
        child: Text('No messages yet. Start a conversation!'),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      itemCount: messages.length +
          (chatState.isLoadingMessages ? 1 : 0),
      itemBuilder: (context, index) {
        if (chatState.isLoadingMessages &&
            index == 0) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            ),
          );
        }

        final messageIndex =
            chatState.isLoadingMessages ? index - 1 : index;

        final message = messages[messageIndex];

        final isMine =
            message.senderId == widget.currentUserId;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            mainAxisAlignment: isMine
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              if (message.type == ChatMessageType.text)
                ChatTextMessageBubble(
                  message: message,
                  isMine: isMine,
                )
              else if (message.type == ChatMessageType.voice)
                ChatVoiceMessageBubble(
                  message: message,
                  isMine: isMine,
                ),
            ],
          ),
        );
      },
    );
  }
}
