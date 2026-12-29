
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/chat_controller.dart';

class ChatMessageInput extends ConsumerStatefulWidget {
  const ChatMessageInput({super.key});

  @override
  ConsumerState<ChatMessageInput> createState() =>
      _ChatMessageInputState();
}

class _ChatMessageInputState extends ConsumerState<ChatMessageInput> {
  final TextEditingController _textController =
      TextEditingController();

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();

    if (text.isEmpty) return;

    await ref
        .read(chatControllerProvider.notifier)
        .sendTextMessage(text);

    if (mounted) {
      _textController.clear();
      setState(() {});
    }
  }

  Future<void> _toggleRecording() async {
    final chatState = ref.read(chatControllerProvider);
    final controller =
        ref.read(chatControllerProvider.notifier);

    if (chatState.isRecordingVoiceMessage) {
      await controller.stopAndSendVoiceMessage();
    } else {
      await controller.startVoiceRecording();
    }
  }

  Future<void> _cancelRecording() async {
    await ref
        .read(chatControllerProvider.notifier)
        .cancelVoiceRecording();
  }

  void _clearError() {
    ref.read(chatControllerProvider.notifier).clearError();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chatState = ref.watch(chatControllerProvider);

    final isRecording = chatState.isRecordingVoiceMessage;
    final isSending = chatState.isSendingMessage;

    final hasText = _textController.text.trim().isNotEmpty;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outlineVariant,
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (chatState.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        chatState.errorMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Dismiss error',
                      onPressed: _clearError,
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (isRecording) ...[
                  Icon(
                    Icons.mic,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Recording voice message...',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cancel recording',
                    onPressed: isSending ? null : _cancelRecording,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ] else ...[
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      minLines: 1,
                      maxLines: 4,
                      enabled: !isSending,
                      textCapitalization:
                          TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: theme
                            .colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.5),
                        contentPadding:
                            const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (_) {
                        setState(() {});
                      },
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                if (isSending)
                  const SizedBox(
                    width: 42,
                    height: 42,
                    child: Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                  )
                else if (!isRecording && hasText)
                  IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: _sendMessage,
                    icon: const Icon(Icons.send),
                  )
                else
                  IconButton.filled(
                    tooltip: isRecording
                        ? 'Stop and send recording'
                        : 'Start voice recording',
                    onPressed: _toggleRecording,
                    style: IconButton.styleFrom(
                      backgroundColor: isRecording
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                    ),
                    icon: Icon(
                      isRecording ? Icons.stop : Icons.mic,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
