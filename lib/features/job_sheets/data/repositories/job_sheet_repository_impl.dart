import '../../domain/entities/job_sheet_entity.dart';
import '../../domain/repositories/job_sheet_repository.dart';
import '../datasources/job_sheet_remote_data_source.dart';

class JobSheetRepositoryImpl implements JobSheetRepository {
  JobSheetRepositoryImpl({
    required this.remoteDataSource,
  });

  final JobSheetRemoteDataSource remoteDataSource;

  @override
  Future<JobSheetEntity?> getJobSheet(
    String jobId, {
    String sheetType = 'work_confirmation',
  }) {
    return remoteDataSource.getJobSheet(
      jobId,
      sheetType: sheetType,
    );
  }

  @override
  Future<JobSheetEntity> submitJobSheet(
    JobSheetSubmission submission,
  ) {
    return remoteDataSource.submitJobSheet(submission);
  }
}