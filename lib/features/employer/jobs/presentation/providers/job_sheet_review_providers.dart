import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/core/network/network_providers.dart';
import 'package:patch_bro/features/employer/jobs/data/datasources/job_sheet_review_remote_data_source.dart';
import 'package:patch_bro/features/employer/jobs/data/repository/job_sheet_review_repository_impl.dart';
import 'package:patch_bro/features/employer/jobs/domain/repository/job_sheet_review_repository.dart';

final jobSheetReviewRemoteDataSourceProvider =
    Provider<JobSheetReviewRemoteDataSource>((ref) {
  return JobSheetReviewRemoteDataSourceImpl(
    apiClient: ref.read(apiClientProvider),
  );
});

final jobSheetReviewRepositoryProvider =
    Provider<JobSheetReviewRepository>((ref) {
  return JobSheetReviewRepositoryImpl(
    remoteDataSource: ref.read(jobSheetReviewRemoteDataSourceProvider),
  );
});