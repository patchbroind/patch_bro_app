class WorkLocationState {
  final double? latitude;
  final double? longitude;
  final String? address;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  const WorkLocationState({
    this.latitude,
    this.longitude,
    this.address,
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
  });

  bool get hasLocation =>
      latitude != null &&
      longitude != null &&
      address != null &&
      address!.trim().isNotEmpty;

  WorkLocationState copyWith({
    double? latitude,
    double? longitude,
    String? address,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WorkLocationState(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}