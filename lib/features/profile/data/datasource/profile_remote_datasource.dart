import 'dart:developer';

import 'package:patch_bro/core/network/api_client.dart';
import 'package:patch_bro/core/network/api_endpoinds.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  // ================================================================
  // SAVE PROFILE
  // ================================================================

  Future<void> saveProfile({
    required String name,
    required String phone,
    required String address1,
    String? address2,
    String? email,
    required String pinCode,
    required String state,
    required double latitude,
    required double longitude,
    required String locationAddress,
    required bool isWorker,
  }) async {
    await _apiClient.put(
      ApiEndpoints.profile,
      data: {
        'name': name.trim(),
        if (email != null) 'email': email.trim(),
        'phone': phone.trim(),
        'address_1': address1.trim(),
        'address_2': address2?.trim().isEmpty == true ? null : address2?.trim(),
        'pin_code': pinCode.trim(),
        'state': state.trim(),
        'latitude': latitude,
        'longitude': longitude,
        'location_address': locationAddress.trim(),
        'is_worker': isWorker,
      },
    );
  }

  // ================================================================
  // GET CURRENT PROFILE
  // ================================================================

  // Future<Map<String, dynamic>?> getCurrentProfile() async {
  //   final response = await _apiClient.get(
  //     ApiEndpoints.profile,
  //   );

  //   final responseData = response.data;

  //   if (responseData is! Map) {
  //     return null;
  //   }

  //   final data = responseData['data'];

  //   if (data is! Map) {
  //     return null;
  //   }

  //   return Map<String, dynamic>.from(data);
  // }

  Future<Map<String, dynamic>?> getCurrentProfile() async {
    final response = await _apiClient.get(ApiEndpoints.profile);

    final responseData = response.data;

    if (responseData is! Map) {
      log('PROFILE DEBUG: Response data is not a Map');
      log('Response: $responseData');
      return null;
    }

    final data = responseData['data'];

    if (data is! Map) {
      log('PROFILE DEBUG: Profile data is not a Map');
      log('Data: $data');
      return null;
    }

    final profileData = Map<String, dynamic>.from(data);

    // ============================================================
    // PROFILE LOCATION DEBUG
    // ============================================================

    log('========== PROFILE LOCATION DEBUG ==========');

    log('Full profile response: $profileData');

    log('Raw location: ${profileData['location']}');

    log(
      'Location type: '
      '${profileData['location']?.runtimeType}',
    );

    log(
      'Location address: '
      '${profileData['location_address']}',
    );

    log('Latitude: ${profileData['latitude']}');

    log('Longitude: ${profileData['longitude']}');

    log('============================================');

    return profileData;
  }

  // ================================================================
  // UPDATE PROFILE LOCATION
  // ================================================================

  Future<void> updateProfileLocation({
    required double latitude,
    required double longitude,
    required String locationAddress,
  }) async {
    await _apiClient.patch(
      ApiEndpoints.profileLocation,
      data: {
        'latitude': latitude,
        'longitude': longitude,
        'location_address': locationAddress.trim(),
      },
    );
  }

  // ================================================================
  // WORKER PROFILE CHECK
  // ================================================================

  Future<bool> hasWorkerProfile() async {
    final response = await _apiClient.get(ApiEndpoints.workerProfileStatus);

    final responseData = response.data;

    log("it is the worker response data: $responseData");

    if (responseData is! Map) {
      return false;
    }

    final data = responseData['data'];

    if (data is! Map) {
      return false;
    }

    return data['exists'] == true;
  }

  // ================================================================
  // EMPLOYER PROFILE CHECK
  // ================================================================

  Future<bool> hasEmployerProfile() async {
    final response = await _apiClient.get(ApiEndpoints.employerProfileStatus);

    final responseData = response.data;

    log("it is the response data: $responseData");

    if (responseData is! Map) {
      return false;
    }

    final data = responseData['data'];

    if (data is! Map) {
      return false;
    }

    return data['exists'] == true;
  }
}
