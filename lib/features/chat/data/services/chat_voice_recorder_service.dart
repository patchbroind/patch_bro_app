
import 'dart:async';
import 'dart:io';

import 'package:record/record.dart';

class RecordedVoiceFile {
  const RecordedVoiceFile({
    required this.path,
    required this.durationMs,
  });

  final String path;
  final int durationMs;
}

class ChatVoiceRecorder {
  ChatVoiceRecorder();

  final AudioRecorder _recorder = AudioRecorder();
  final Stopwatch _stopwatch = Stopwatch();

  bool _isRecording = false;

  bool get isRecording => _isRecording;

  /// Requests microphone permission and starts recording.
  Future<void> startRecording(String conversationId) async {
    if (_isRecording) return;

    final hasPermission = await _recorder.hasPermission();

    if (!hasPermission) {
      throw Exception('Microphone permission is required.');
    }

    final directory = await Directory.systemTemp.createTemp(
      'patchbro_chat_',
    );

    final filePath =
        '${directory.path}/voice_${DateTime.now().microsecondsSinceEpoch}.m4a';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: filePath,
    );

    _stopwatch
      ..reset()
      ..start();

    _isRecording = true;
  }

  /// Stops recording and returns the recorded file.
  Future<RecordedVoiceFile?> stopRecording() async {
    if (!_isRecording) return null;

    _stopwatch.stop();

    final durationMs = _stopwatch.elapsedMilliseconds;
    final path = await _recorder.stop();

    _isRecording = false;

    if (path == null || durationMs <= 0) {
      return null;
    }

    final file = File(path);

    if (!await file.exists() || await file.length() == 0) {
      return null;
    }

    return RecordedVoiceFile(
      path: path,
      durationMs: durationMs,
    );
  }

  /// Cancels recording without saving it.
  Future<void> cancelRecording() async {
    if (!_isRecording) return;

    await _recorder.cancel();

    _stopwatch
      ..stop()
      ..reset();

    _isRecording = false;
  }

  Future<void> dispose() async {
    if (_isRecording) {
      await cancelRecording();
    }

    await _recorder.dispose();
  }
}
