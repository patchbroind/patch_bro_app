
import 'dart:typed_data';

import 'package:patch_bro/features/worker/profile/data/datasource/worker_avatar_remote_data_source.dart';
import 'package:patch_bro/features/worker/profile/domain/repository/worker_avatar_repository.dart';

class WorkerAvatarRepositoryImpl implements WorkerAvatarRepository {
  WorkerAvatarRepositoryImpl(this._remoteDataSource);

  final WorkerAvatarRemoteDataSource _remoteDataSource;

  @override
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String extension,
    required String contentType,
    String? previousAvatarUrl,
  }) {
    return _remoteDataSource.uploadAvatar(
      userId: userId,
      bytes: bytes,
      extension: extension,
      contentType: contentType,
      previousAvatarUrl: previousAvatarUrl,
    );
  }

  @override
  Future<void> removeAvatar({
    required String userId,
    required String? avatarUrl,
  }) {
    return _remoteDataSource.removeAvatar(
      userId: userId,
      avatarUrl: avatarUrl,
    );
  }
}
