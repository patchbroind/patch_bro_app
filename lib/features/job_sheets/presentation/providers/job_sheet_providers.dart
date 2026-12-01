import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/network_providers.dart';
import '../../data/datasources/job_sheet_remote_data_source.dart';
import '../../data/repositories/job_sheet_repository_impl.dart';
import '../../domain/entities/job_sheet_entity.dart';
import '../../domain/repositories/job_sheet_repository.dart';

final jobSheetRemoteDataSourceProvider =
    Provider<JobSheetRemoteDataSource>((ref) {
  return JobSheetRemoteDataSourceImpl(
    apiClient: ref.read(apiClientProvider),
  );
});

final jobSheetRepositoryProvider =
    Provider<JobSheetRepository>((ref) {
  return JobSheetRepositoryImpl(
    remoteDataSource: ref.read(jobSheetRemoteDataSourceProvider),
  );
});

/// Fetches the Work Confirmation Sheet.
/// Returns null when no confirmation sheet exists.
final workConfirmationSheetProvider =
    FutureProvider.family<JobSheetEntity?, String>((ref, jobId) {
  return ref
      .watch(jobSheetRepositoryProvider)
      .getJobSheet(
        jobId,
        sheetType: 'work_confirmation',
      );
});

/// Fetches the Work Completion Sheet.
/// Returns null when no completion sheet exists.
final workCompletionSheetProvider =
    FutureProvider.family<JobSheetEntity?, String>((ref, jobId) {
  return ref
      .watch(jobSheetRepositoryProvider)
      .getJobSheet(
        jobId,
        sheetType: 'work_completion',
      );
});

/// Legacy/default provider.
///
/// Existing screens using jobSheetProvider(jobId)
/// will continue to work.
///
/// Defaults to Work Confirmation Sheet.
final jobSheetProvider =
    FutureProvider.family<JobSheetEntity?, String>((ref, jobId) {
  return ref
      .watch(jobSheetRepositoryProvider)
      .getJobSheet(jobId);
});