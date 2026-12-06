
import 'package:patch_bro/core/network/api_client.dart';
import 'package:patch_bro/core/network/api_endpoinds.dart';

import '../models/worker_elite_progress_model.dart';

class WorkerEliteProgressRemoteDataSource {
  WorkerEliteProgressRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<WorkerEliteProgressModel> getProgress() async {
    final response = await _apiClient.get(
      ApiEndpoints.workerEliteProgress,
    );

    final responseData = response.data;

    if (responseData is! Map) {
      throw const FormatException(
        'Invalid Elite Worker progress response.',
      );
    }

    if (responseData['success'] != true) {
      throw const FormatException(
        'Unable to load Elite Worker progress.',
      );
    }

    final data = responseData['data'];

    if (data is! Map) {
      throw const FormatException(
        'Elite Worker progress data is missing.',
      );
    }

    return WorkerEliteProgressModel.fromMap(
      Map<String, dynamic>.from(data),
    );
  }
}
