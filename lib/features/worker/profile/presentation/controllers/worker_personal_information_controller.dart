import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:patch_bro/core/errors/app_error_message.dart';
import 'package:patch_bro/features/profile/domain/entities/profile_location.dart';
import 'package:patch_bro/features/profile/presentation/providers/profile_providers.dart';

import '../../domain/entities/worker_personal_information_entity.dart';
import 'worker_personal_information_state.dart';

class WorkerPersonalInformationController
    extends Notifier<WorkerPersonalInformationState> {
  @override
  WorkerPersonalInformationState build() {
    return const WorkerPersonalInformationState();
  }

  Future<void> loadProfile() async {
    if (state.isLoading || state.isSaving) return;

    state = state.copyWith(
      status: WorkerPersonalInformationStatus.loading,
      clearError: true,
    );

    try {
      final data = await ref
          .read(profileRepositoryProvider)
          .getCurrentProfile();

      if (data == null) {
        state = state.copyWith(
          status: WorkerPersonalInformationStatus.failure,
          errorMessage: 'Personal information is unavailable.',
        );
        return;
      }

      state = state.copyWith(
        status: WorkerPersonalInformationStatus.success,
        profile: WorkerPersonalInformationEntity.fromMap(data),
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        status: WorkerPersonalInformationStatus.failure,
        errorMessage: AppErrorMessage.from(error),
      );
    }
  }

  Future<bool> saveProfile({
    required String name,
    required String phone,
    required String address1,
    required String address2,
    required String pinCode,
    required String stateName,
    required ProfileLocation location,
    String? email,
  }) async {
    if (state.isSaving) return false;

    state = state.copyWith(
      status: WorkerPersonalInformationStatus.saving,
      clearError: true,
    );

    try {
      await ref
          .read(profileRepositoryProvider)
          .saveProfile(
            name: name.trim(),
            phone: phone.trim(),
            address1: address1.trim(),
            address2: address2.trim(),
            email: email?.trim(),
            pinCode: pinCode.trim(),
            state: stateName.trim(),
            latitude: location.latitude,
            longitude: location.longitude,
            locationAddress: location.address,
            isWorker: true,
          );

      final data = await ref
          .read(profileRepositoryProvider)
          .getCurrentProfile();

      state = state.copyWith(
        status: WorkerPersonalInformationStatus.success,
        profile: data == null
            ? WorkerPersonalInformationEntity(
                name: name.trim(),
                phone: phone.trim(),
                address1: address1.trim(),
                address2: address2.trim(),
                pinCode: pinCode.trim(),
                state: stateName.trim(),
                locationAddress: location.address,
                location: location,
              )
            : WorkerPersonalInformationEntity.fromMap(data),
        clearError: true,
      );

      return true;
    } catch (error) {
      state = state.copyWith(
        status: WorkerPersonalInformationStatus.failure,
        errorMessage: AppErrorMessage.from(error),
      );

      return false;
    }
  }
}
