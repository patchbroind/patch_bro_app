
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/chat_message.dart';
import '../providers/chat_providers.dart';
import 'chat_voice_playback_state.dart';

final chatVoicePlaybackControllerProvider =
    NotifierProvider<
        ChatVoicePlaybackController,
        ChatVoicePlaybackState>(
  ChatVoicePlaybackController.new,
);

class ChatVoicePlaybackController
    extends Notifier<ChatVoicePlaybackState> {
  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration>? _durationSubscription;

  @override
  ChatVoicePlaybackState build() {
    final player = ref.watch(chatVoicePlayerProvider);

    _playerStateSubscription =
        player.onPlayerStateChanged.listen(_handlePlayerState);

    _positionSubscription =
        player.onPositionChanged.listen((position) {
      state = state.copyWith(position: position);
    });

    _durationSubscription =
        player.onDurationChanged.listen((duration) {
      state = state.copyWith(duration: duration);
    });

    ref.onDispose(() {
      _playerStateSubscription?.cancel();
      _positionSubscription?.cancel();
      _durationSubscription?.cancel();
    });

    return const ChatVoicePlaybackState();
  }

  Future<void> playMessage(ChatMessage message) async {
    if (message.type != ChatMessageType.voice ||
        message.voiceStoragePath == null ||
        message.voiceStoragePath!.isEmpty) {
      return;
    }

    final player = ref.read(chatVoicePlayerProvider);
    final repository = ref.read(chatRepositoryProvider);

    if (state.currentMessageId == message.id && state.isPaused) {
      await player.resume();
      return;
    }

    if (state.currentMessageId == message.id && state.isPlaying) {
      await player.pause();
      return;
    }

    state = state.copyWith(
      currentMessageId: message.id,
      position: Duration.zero,
      duration: Duration.zero,
      isLoading: true,
      clearError: true,
    );

    try {
      final audioUrl = await repository.getVoiceMessageUrl(
        message.voiceStoragePath!,
      );

      await player.play(audioUrl);

      state = state.copyWith(
        currentMessageId: message.id,
        isLoading: false,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> pausePlayback() async {
    await ref.read(chatVoicePlayerProvider).pause();
  }

  Future<void> resumePlayback() async {
    await ref.read(chatVoicePlayerProvider).resume();
  }

  Future<void> stopPlayback() async {
    await ref.read(chatVoicePlayerProvider).stop();

    state = const ChatVoicePlaybackState();
  }

  void _handlePlayerState(PlayerState playerState) {
    if (playerState == PlayerState.completed) {
      state = state.copyWith(
        playerState: PlayerState.stopped,
        position: Duration.zero,
        isLoading: false,
      );
      return;
    }

    state = state.copyWith(
      playerState: playerState,
    );
  }
}
