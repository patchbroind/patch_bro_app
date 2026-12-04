
import 'package:flutter/foundation.dart';

import '../../domain/entities/worker_personal_information_entity.dart';

enum WorkerPersonalInformationStatus {
  initial,
  loading,
  saving,
  success,
  failure,
}

@immutable
class WorkerPersonalInformationState {
  const WorkerPersonalInformationState({
    this.status = WorkerPersonalInformationStatus.initial,
    this.profile,
    this.errorMessage,
  });

  final WorkerPersonalInformationStatus status;
  final WorkerPersonalInformationEntity? profile;
  final String? errorMessage;

  bool get isLoading =>
      status == WorkerPersonalInformationStatus.loading;

  bool get isSaving =>
      status == WorkerPersonalInformationStatus.saving;

  WorkerPersonalInformationState copyWith({
    WorkerPersonalInformationStatus? status,
    WorkerPersonalInformationEntity? profile,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WorkerPersonalInformationState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
