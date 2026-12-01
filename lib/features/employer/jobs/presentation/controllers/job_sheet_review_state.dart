class JobSheetReviewState {
  const JobSheetReviewState({
    this.isLoading = false,
    this.errorMessage,
  });

  final bool isLoading;
  final String? errorMessage;

  JobSheetReviewState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return JobSheetReviewState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
