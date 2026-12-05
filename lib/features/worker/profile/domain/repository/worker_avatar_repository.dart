
import 'dart:typed_data';

abstract interface class WorkerAvatarRepository {
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String extension,
    required String contentType,
    String? previousAvatarUrl,
  });

  Future<void> removeAvatar({
    required String userId,
    required String? avatarUrl,
  });
}
