import '../entities/job_sheet_entity.dart';

abstract class JobSheetRepository {
  Future<JobSheetEntity?> getJobSheet(
    String jobId, {
    String sheetType = 'work_confirmation',
  });

  Future<JobSheetEntity> submitJobSheet(
    JobSheetSubmission submission,
  );
}