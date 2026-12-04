
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/entities/worker_aadhaar_verification_entity.dart';

@immutable
class WorkerAadhaarState {
  const WorkerAadhaarState({
    this.verification = const WorkerAadhaarVerificationEntity(
      status: 'not_submitted',
    ),
    this.frontImage,
    this.backImage,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final WorkerAadhaarVerificationEntity verification;

  final XFile? frontImage;
  final XFile? backImage;

  final bool isLoading;
  final bool isSubmitting;

  final String? errorMessage;

  bool get hasFrontImage => frontImage != null;

  bool get hasBackImage => backImage != null;

  bool get canSubmit =>
      hasFrontImage &&
      hasBackImage &&
      !isLoading &&
      !isSubmitting &&
      !verification.isPending &&
      !verification.isVerified;

  WorkerAadhaarState copyWith({
    WorkerAadhaarVerificationEntity? verification,
    XFile? frontImage,
    XFile? backImage,
    bool clearFrontImage = false,
    bool clearBackImage = false,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WorkerAadhaarState(
      verification: verification ?? this.verification,
      frontImage: clearFrontImage ? null : frontImage ?? this.frontImage,
      backImage: clearBackImage ? null : backImage ?? this.backImage,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
