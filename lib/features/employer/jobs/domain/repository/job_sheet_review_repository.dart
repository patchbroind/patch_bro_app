abstract interface class JobSheetReviewRepository {
  Future<void> reviewJobSheet({
    required String jobId,
    required String sheetType,
    required String action,
    String? message,
  });
}