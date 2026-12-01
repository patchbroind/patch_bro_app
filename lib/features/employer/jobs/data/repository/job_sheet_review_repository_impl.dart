import 'package:patch_bro/features/employer/jobs/data/datasources/job_sheet_review_remote_data_source.dart';
import 'package:patch_bro/features/employer/jobs/domain/repository/job_sheet_review_repository.dart';

class JobSheetReviewRepositoryImpl implements JobSheetReviewRepository {
  JobSheetReviewRepositoryImpl({
    required this._remoteDataSource,
  });

  final JobSheetReviewRemoteDataSource _remoteDataSource;

  @override
  Future<void> reviewJobSheet({
    required String jobId,
    required String sheetType,
    required String action,
    String? message,
  }) {
    return _remoteDataSource.reviewJobSheet(
      jobId: jobId,
      sheetType: sheetType,
      action: action,
      message: message,
    );
  }
}