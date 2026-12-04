
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:patch_bro/core/errors/app_error_message.dart';

import '../../domain/repository/worker_aadhaar_repository.dart';
import '../providers/worker_aadhaar_providers.dart';
import 'worker_aadhaar_state.dart';

class WorkerAadhaarController extends Notifier<WorkerAadhaarState> {
  WorkerAadhaarRepository get _repository {
    return ref.read(workerAadhaarRepositoryProvider);
  }

  static const int maxFileSize = 5 * 1024 * 1024;

  @override
  WorkerAadhaarState build() {
    return const WorkerAadhaarState();
  }

  // ============================================================
  // LOAD STATUS
  // ============================================================

  Future<void> loadStatus() async {
    if (state.isLoading || state.isSubmitting) return;

    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final verification = await _repository.getVerificationStatus();

      state = state.copyWith(
        verification: verification,
        isLoading: false,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: AppErrorMessage.from(error),
      );
    }
  }

  // ============================================================
  // SELECT FRONT IMAGE
  // ============================================================

  void setFrontImage(XFile image) {
    state = state.copyWith(
      frontImage: image,
      clearError: true,
    );
  }

  // ============================================================
  // SELECT BACK IMAGE
  // ============================================================

  void setBackImage(XFile image) {
    state = state.copyWith(
      backImage: image,
      clearError: true,
    );
  }

  // ============================================================
  // REMOVE IMAGES
  // ============================================================

  void removeFrontImage() {
    state = state.copyWith(
      clearFrontImage: true,
      clearError: true,
    );
  }

  void removeBackImage() {
    state = state.copyWith(
      clearBackImage: true,
      clearError: true,
    );
  }

  // ============================================================
  // SUBMIT AADHAAR
  // ============================================================

  Future<bool> submitAadhaar() async {
    if (state.isSubmitting || state.isLoading) return false;

    if (state.verification.isPending || state.verification.isVerified) {
      return false;
    }

    final frontImage = state.frontImage;
    final backImage = state.backImage;

    if (frontImage == null || backImage == null) {
      state = state.copyWith(
        errorMessage: 'Please upload both sides of your Aadhaar card.',
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
    );

    try {
      final frontSize = await frontImage.length();
      final backSize = await backImage.length();

      if (frontSize == 0 || backSize == 0) {
        throw Exception('Selected image is empty.');
      }

      if (frontSize > maxFileSize || backSize > maxFileSize) {
        throw Exception('Each image must be 5 MB or smaller.');
      }

      final verification = await _repository.submitAadhaar(
        frontImage: frontImage,
        backImage: backImage,
      );

      state = state.copyWith(
        verification: verification,
        isSubmitting: false,
        clearFrontImage: true,
        clearBackImage: true,
        clearError: true,
      );

      return true;
    } catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: AppErrorMessage.from(error),
      );

      return false;
    }
  }
}
