
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

@immutable
class WorkerAvatarState {
  const WorkerAvatarState({
    this.isUploading = false,
    this.previewBytes,
    this.errorMessage,
  });

  final bool isUploading;
  final Uint8List? previewBytes;
  final String? errorMessage;

  WorkerAvatarState copyWith({
    bool? isUploading,
    Uint8List? previewBytes,
    String? errorMessage,
    bool clearPreview = false,
    bool clearError = false,
  }) {
    return WorkerAvatarState(
      isUploading: isUploading ?? this.isUploading,
      previewBytes: clearPreview ? null : previewBytes ?? this.previewBytes,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
