import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/work_location_providers.dart';
import 'work_location_state.dart';


class WorkLocationController extends Notifier<WorkLocationState> {
  @override
  WorkLocationState build() {
    return const WorkLocationState();
  }

  /// Load saved work location from backend.
  Future<void> loadSavedLocation() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final location = await ref
          .read(workLocationRepositoryProvider)
          .getWorkLocation();

      state = state.copyWith(
        latitude: location.latitude,
        longitude: location.longitude,
        address: location.address,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Select a location from map or GPS.
  void selectLocation({
    required double latitude,
    required double longitude,
    required String address,
  }) {
    state = state.copyWith(
      latitude: latitude,
      longitude: longitude,
      address: address,
      clearError: true,
    );
  }

  /// Update address after reverse geocoding.
  void updateAddress(String address) {
    state = state.copyWith(
      address: address,
      clearError: true,
    );
  }

  /// Save selected location to backend.
  Future<bool> saveLocation() async {
    if (!state.hasLocation) {
      state = state.copyWith(
        errorMessage: 'Please select a location first.',
      );
      return false;
    }

    state = state.copyWith(
      isSaving: true,
      clearError: true,
    );

    try {
      final savedLocation = await ref
          .read(workLocationRepositoryProvider)
          .saveWorkLocation(
            latitude: state.latitude!,
            longitude: state.longitude!,
            address: state.address!,
          );

      state = state.copyWith(
        latitude: savedLocation.latitude,
        longitude: savedLocation.longitude,
        address: savedLocation.address,
        isSaving: false,
      );

      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: e.toString(),
      );

      return false;
    }
  }

  /// Clear currently selected location.
  void clearSelection() {
    state = const WorkLocationState();
  }
}