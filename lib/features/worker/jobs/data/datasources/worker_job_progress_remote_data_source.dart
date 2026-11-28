import 'package:patch_bro/core/network/api_client.dart';
import 'package:patch_bro/core/network/api_endpoinds.dart';

import '../models/worker_job_progress_model.dart';

class WorkerJobProgressRemoteDataSource {
  WorkerJobProgressRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  /// Updates the worker's journey progress:
  /// not_started -> on_the_way -> reached
  Future<WorkerJobProgressModel> updateProgress({
    required String jobId,
    required String status,
  }) async {
    final response = await _apiClient.patch(
      ApiEndpoints.workerJobProgress(jobId),
      data: {
        'status': status,
      },
    );

    final responseData = response.data;

    if (responseData is! Map ||
        responseData['data'] is! Map) {
      throw const FormatException(
        'Invalid worker progress response',
      );
    }

    return WorkerJobProgressModel.fromMap(
      Map<String, dynamic>.from(responseData['data']),
    );
  }

  /// Starts the actual job.
  ///
  /// Backend validates:
  /// - Worker is assigned to this job.
  /// - Worker has reached the location.
  /// - Work confirmation job sheet is confirmed.
  /// - Job is ready to start.
  ///
  /// Backend changes job status to in_progress.
  Future<void> startWork({
    required String jobId,
  }) async {
    await _apiClient.patch(
      ApiEndpoints.workerJobStart(jobId),
    );
  }
}