
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

class ChatVoicePlayer {
  final AudioPlayer _player = AudioPlayer();

  Stream<PlayerState> get onPlayerStateChanged =>
      _player.onPlayerStateChanged;

  Stream<Duration> get onPositionChanged =>
      _player.onPositionChanged;

  Stream<Duration> get onDurationChanged =>
      _player.onDurationChanged;

  Future<void> play(String audioUrl) async {
    await _player.stop();
    await _player.play(UrlSource(audioUrl));
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> resume() async {
    await _player.resume();
  }

  Future<void> stop() async {
    await _player.stop();
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
