
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:patch_bro/core/errors/app_error_message.dart';
import 'package:patch_bro/features/auth/presentation/providers/auth_providers.dart';

import '../providers/worker_avatar_providers.dart';
import 'worker_avatar_state.dart';

class WorkerAvatarController extends Notifier<WorkerAvatarState> {
  static const int _maxFileSize = 5 * 1024 * 1024;

  final ImagePicker _imagePicker = ImagePicker();

  @override
  WorkerAvatarState build() {
    return const WorkerAvatarState();
  }

  Future<bool> pickAndUpload({
    required ImageSource source,
    required String? currentAvatarUrl,
  }) async {
    if (state.isUploading) return false;

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (pickedFile == null) return false;

      final extension = pickedFile.name
          .split('.')
          .last
          .toLowerCase();

      const supportedTypes = {
        'jpg': 'image/jpeg',
        'jpeg': 'image/jpeg',
        'png': 'image/png',
        'webp': 'image/webp',
      };

      final contentType = supportedTypes[extension];

      if (contentType == null) {
        state = state.copyWith(
          errorMessage: 'Please select a JPG, PNG or WebP image.',
          clearPreview: true,
        );
        return false;
      }

      final bytes = await pickedFile.readAsBytes();

      if (bytes.length > _maxFileSize) {
        state = state.copyWith(
          errorMessage: 'Profile picture must be smaller than 5 MB.',
          clearPreview: true,
        );
        return false;
      }

      state = state.copyWith(
        isUploading: true,
        previewBytes: bytes,
        clearError: true,
      );

      final supabase = ref.read(supabaseClientProvider);
      final userId = supabase.auth.currentUser?.id;

      if (userId == null) {
        throw StateError('Your session has expired. Please log in again.');
      }

      await ref.read(workerAvatarRepositoryProvider).uploadAvatar(
        userId: userId,
        bytes: bytes,
        extension: extension == 'jpeg' ? 'jpg' : extension,
        contentType: contentType,
        previousAvatarUrl: currentAvatarUrl,
      );

      state = state.copyWith(
        isUploading: false,
        clearPreview: true,
        clearError: true,
      );

      return true;
    } catch (error) {
      state = state.copyWith(
        isUploading: false,
        clearPreview: true,
        errorMessage: AppErrorMessage.from(error),
      );

      return false;
    }
  }

  Future<bool> removeAvatar({
    required String? currentAvatarUrl,
  }) async {
    if (state.isUploading) return false;

    try {
      state = state.copyWith(
        isUploading: true,
        clearError: true,
      );

      final supabase = ref.read(supabaseClientProvider);
      final userId = supabase.auth.currentUser?.id;

      if (userId == null) {
        throw StateError('Your session has expired. Please log in again.');
      }

      await ref.read(workerAvatarRepositoryProvider).removeAvatar(
        userId: userId,
        avatarUrl: currentAvatarUrl,
      );

      state = state.copyWith(
        isUploading: false,
        clearPreview: true,
        clearError: true,
      );

      return true;
    } catch (error) {
      state = state.copyWith(
        isUploading: false,
        errorMessage: AppErrorMessage.from(error),
      );

      return false;
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
