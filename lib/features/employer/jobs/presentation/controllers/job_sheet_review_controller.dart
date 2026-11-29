import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:patch_bro/features/employer/jobs/presentation/controllers/job_sheet_review_state.dart';
import 'package:patch_bro/features/employer/jobs/presentation/providers/job_sheet_review_providers.dart';


class JobSheetReviewController
    extends StateNotifier<JobSheetReviewState> {
  JobSheetReviewController(
    this._ref,
    this.jobId,
  ) : super(const JobSheetReviewState());

  final Ref _ref;
  final String jobId;

  Future<bool> review({
    required String sheetType,
    required String action,
    String? message,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      await _ref.read(jobSheetReviewRepositoryProvider).reviewJobSheet(
        jobId: jobId,
        sheetType: sheetType,
        action: action,
        message: message,
      );

      state = const JobSheetReviewState();

      return true;
    } catch (e) {
      state = JobSheetReviewState(
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );

      return false;
    }
  }
}

final jobSheetReviewControllerProvider =
    StateNotifierProvider.family<
        JobSheetReviewController,
        JobSheetReviewState,
        String>((ref, jobId) {
  return JobSheetReviewController(ref, jobId);
});