
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import 'package:patch_bro/core/network/api_client.dart';
import 'package:patch_bro/core/network/api_endpoinds.dart';

import '../models/worker_aadhaar_verification_model.dart';

class WorkerAadhaarRemoteDataSource {
  WorkerAadhaarRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  // ============================================================
  // GET VERIFICATION STATUS
  // ============================================================

  Future<WorkerAadhaarVerificationModel> getVerificationStatus() async {
    final response = await _apiClient.get(
      ApiEndpoints.workerIdVerification,
    );

    final responseData = response.data;

    if (responseData is! Map) {
      throw Exception('Invalid verification response.');
    }

    final data = responseData['data'];

    if (data is! Map) {
      throw Exception('Verification information is unavailable.');
    }

    return WorkerAadhaarVerificationModel.fromMap(
      Map<String, dynamic>.from(data),
    );
  }

  // ============================================================
  // SUBMIT AADHAAR
  // ============================================================

  Future<WorkerAadhaarVerificationModel> submitAadhaar({
    required XFile frontImage,
    required XFile backImage,
  }) async {
    final frontMimeType = _getMimeType(frontImage);
    final backMimeType = _getMimeType(backImage);

    final frontBytes = await frontImage.readAsBytes();
    final backBytes = await backImage.readAsBytes();

    final formData = FormData.fromMap({
      'front_image': MultipartFile.fromBytes(
        frontBytes,
        filename: _fileName(frontImage, 'front'),
        contentType: DioMediaType.parse(frontMimeType),
      ),
      'back_image': MultipartFile.fromBytes(
        backBytes,
        filename: _fileName(backImage, 'back'),
        contentType: DioMediaType.parse(backMimeType),
      ),
    });

    final response = await _apiClient.post(
      ApiEndpoints.workerIdVerification,
      data: formData,
      options: Options(
        contentType: 'multipart/form-data',
      ),
    );

    final responseData = response.data;

    if (responseData is! Map) {
      throw Exception('Invalid Aadhaar submission response.');
    }

    final data = responseData['data'];

    if (data is! Map) {
      throw Exception('Unable to read Aadhaar submission status.');
    }

    return WorkerAadhaarVerificationModel.fromMap(
      Map<String, dynamic>.from(data),
    );
  }

  // ============================================================
  // MIME TYPE
  // ============================================================

  String _getMimeType(XFile file) {
    final mimeType = file.mimeType?.toLowerCase();

    if (mimeType != null &&
        const [
          'image/jpeg',
          'image/png',
          'image/webp',
        ].contains(mimeType)) {
      return mimeType;
    }

    final path = file.path.toLowerCase();

    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) {
      return 'image/jpeg';
    }

    if (path.endsWith('.png')) {
      return 'image/png';
    }

    if (path.endsWith('.webp')) {
      return 'image/webp';
    }

    throw Exception('Please select a JPG, PNG or WebP image.');
  }

  String _fileName(XFile file, String side) {
    final mimeType = _getMimeType(file);

    final extension = switch (mimeType) {
      'image/jpeg' => 'jpg',
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };

    return 'aadhaar_$side.$extension';
  }
}
