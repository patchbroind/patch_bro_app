
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/chat_message.dart';
import '../controllers/chat_voice_playback_controller.dart';

class ChatVoiceMessageBubble extends ConsumerWidget {
  const ChatVoiceMessageBubble({
    super.key,
    required this.message,
    required this.isMine,
  });

  final ChatMessage message;
  final bool isMine;

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final playbackState =
        ref.watch(chatVoicePlaybackControllerProvider);

    final isCurrentMessage =
        playbackState.currentMessageId == message.id;

    final isPlaying =
        isCurrentMessage && playbackState.isPlaying;

    final isLoading =
        isCurrentMessage && playbackState.isLoading;

    final position = isCurrentMessage
        ? playbackState.position
        : Duration.zero;

    final duration = isCurrentMessage
        ? playbackState.duration
        : Duration(milliseconds: message.voiceDurationMs ?? 0);

    final progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;

    final backgroundColor = isMine
        ? theme.colorScheme.primary.withValues(alpha: 0.10)
        : theme.colorScheme.surface;

    final foregroundColor = theme.colorScheme.onSurface;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: isLoading
                ? null
                : () {
                    ref
                        .read(
                          chatVoicePlaybackControllerProvider
                              .notifier,
                        )
                        .playMessage(message);
                  },
            icon: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : Icon(
                    isPlaying
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_fill,
                    color: theme.colorScheme.primary,
                    size: 34,
                  ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 40,
              minHeight: 40,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 3,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor:
                      theme.colorScheme.outlineVariant,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isCurrentMessage && isPlaying
                          ? _formatDuration(position)
                          : _formatDuration(duration),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: foregroundColor,
                        fontSize: 11,
                      ),
                    ),
                    Icon(
                      Icons.mic,
                      size: 15,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
