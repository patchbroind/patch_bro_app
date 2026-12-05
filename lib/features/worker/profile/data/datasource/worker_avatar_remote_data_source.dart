
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class WorkerAvatarRemoteDataSource {
  WorkerAvatarRemoteDataSource(this._supabase);

  final SupabaseClient _supabase;

  static const String _bucket = 'worker-avatars';

  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String extension,
    required String contentType,
    String? previousAvatarUrl,
  }) async {
    final storagePath =
        '$userId/${DateTime.now().microsecondsSinceEpoch}.$extension';

    // 1. Upload the new image.
    await _supabase.storage.from(_bucket).uploadBinary(
      storagePath,
      bytes,
      fileOptions: FileOptions(
        contentType: contentType,
        upsert: false,
      ),
    );

    final publicUrl =
        _supabase.storage.from(_bucket).getPublicUrl(storagePath);

    try {
      // 2. Save the new URL in worker_profiles.
      final updated = await _supabase
          .from('worker_profiles')
          .update({
            'avatar_url': publicUrl,
          })
          .eq('id', userId)
          .select('id')
          .maybeSingle();

      if (updated == null) {
        throw StateError(
          'Worker profile not found. Unable to save profile picture.',
        );
      }
    } catch (_) {
      // Roll back the newly uploaded object if the database
      // update fails.
      try {
        await _supabase.storage.from(_bucket).remove([storagePath]);
      } catch (_) {
        // Preserve the original database error.
      }

      rethrow;
    }

    // 3. Remove the old image only after the database update
    // succeeds. Cleanup failure must not invalidate the new URL.
    final previousPath = _extractStoragePath(previousAvatarUrl);

    if (previousPath != null && previousPath != storagePath) {
      try {
        await _supabase.storage.from(_bucket).remove([previousPath]);
      } catch (_) {
        // Old image cleanup is best-effort.
      }
    }

    return publicUrl;
  }

  Future<void> removeAvatar({
    required String userId,
    required String? avatarUrl,
  }) async {
    // Clear the database first.
    await _supabase
        .from('worker_profiles')
        .update({
          'avatar_url': null,
        })
        .eq('id', userId);

    // Then delete the stored image.
    final storagePath = _extractStoragePath(avatarUrl);

    if (storagePath != null) {
      try {
        await _supabase.storage.from(_bucket).remove([storagePath]);
      } catch (_) {
        // The profile remains valid even if storage cleanup fails.
      }
    }
  }

  String? _extractStoragePath(String? publicUrl) {
    if (publicUrl == null || publicUrl.trim().isEmpty) {
      return null;
    }

    try {
      final uri = Uri.parse(publicUrl);
      final segments = uri.pathSegments;

      final bucketIndex = segments.indexOf(_bucket);

      if (bucketIndex == -1 ||
          bucketIndex + 1 >= segments.length) {
        return null;
      }

      return segments
          .skip(bucketIndex + 1)
          .map(Uri.decodeComponent)
          .join('/');
    } catch (_) {
      return null;
    }
  }
}
