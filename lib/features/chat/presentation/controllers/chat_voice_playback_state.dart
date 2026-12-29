
import 'package:audioplayers/audioplayers.dart';

class ChatVoicePlaybackState {
  const ChatVoicePlaybackState({
    this.currentMessageId,
    this.playerState = PlayerState.stopped,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isLoading = false,
    this.errorMessage,
  });

  final String? currentMessageId;
  final PlayerState playerState;
  final Duration position;
  final Duration duration;
  final bool isLoading;
  final String? errorMessage;

  bool get isPlaying => playerState == PlayerState.playing;

  bool get isPaused => playerState == PlayerState.paused;

  bool get isStopped => playerState == PlayerState.stopped;

  ChatVoicePlaybackState copyWith({
    String? currentMessageId,
    PlayerState? playerState,
    Duration? position,
    Duration? duration,
    bool? isLoading,
    String? errorMessage,
    bool clearCurrentMessage = false,
    bool clearError = false,
  }) {
    return ChatVoicePlaybackState(
      currentMessageId: clearCurrentMessage
          ? null
          : currentMessageId ?? this.currentMessageId,
      playerState: playerState ?? this.playerState,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isLoading: isLoading ?? this.isLoading,
      errorMessage:
          clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
