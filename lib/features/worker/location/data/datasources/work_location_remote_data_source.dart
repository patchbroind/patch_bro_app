import 'package:patch_bro/core/network/api_client.dart';
import 'package:patch_bro/core/network/api_endpoinds.dart';

import '../models/work_location_model.dart';

class WorkLocationRemoteDataSource {
  WorkLocationRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  // ================================================================
  // GET WORK LOCATION
  // ================================================================

  Future<WorkLocationModel> getWorkLocation() async {
    final response = await _apiClient.get(
      ApiEndpoints.workerWorkLocation,
    );

    final responseData = response.data;

    if (responseData is! Map) {
      throw Exception('Invalid work location response.');
    }

    final data = responseData['data'];

    if (data is! Map) {
      throw Exception('Work location data not found.');
    }

    return WorkLocationModel.fromJson(
      Map<String, dynamic>.from(data),
    );
  }

  // ================================================================
  // SAVE WORK LOCATION
  // ================================================================

  Future<WorkLocationModel> saveWorkLocation({
    required double latitude,
    required double longitude,
    required String address,
  }) async {
    final response = await _apiClient.patch(
      ApiEndpoints.workerWorkLocation,
      data: {
        'latitude': latitude,
        'longitude': longitude,
        'address': address.trim(),
      },
    );

    final responseData = response.data;

    if (responseData is! Map) {
      throw Exception('Invalid save work location response.');
    }

    final data = responseData['data'];

    if (data is! Map) {
      throw Exception('Saved work location data not found.');
    }

    return WorkLocationModel.fromJson(
      Map<String, dynamic>.from(data),
    );
  }
}