
import 'package:dio/dio.dart';
import 'package:patch_bro/core/network/api_client.dart';
import 'package:patch_bro/core/network/api_endpoinds.dart';

import '../../domain/entities/job_sheet_entity.dart';
import '../models/job_sheet_model.dart';

abstract class JobSheetRemoteDataSource {
  Future<JobSheetEntity?> getJobSheet(
    String jobId, {
    String sheetType = 'work_confirmation',
  });

  Future<JobSheetEntity> submitJobSheet(
    JobSheetSubmission submission,
  );
}

class JobSheetRemoteDataSourceImpl
    implements JobSheetRemoteDataSource {
  JobSheetRemoteDataSourceImpl({
    required this.apiClient,
  });

  final ApiClient apiClient;

  @override
  Future<JobSheetEntity?> getJobSheet(
    String jobId, {
    String sheetType = 'work_confirmation',
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.jobSheet(jobId),
      queryParameters: {
        'sheet_type': sheetType,
      },
    );

    final responseData = response.data;

    if (responseData == null) {
      return null;
    }

    final responseMap = _asMap(responseData);

    if (responseMap.isEmpty) {
      return null;
    }

    // Handle wrapped API response.
    if (responseMap.containsKey('data')) {
      final wrappedData = responseMap['data'];

      // No sheet exists.
      if (wrappedData == null) {
        return null;
      }

      if (wrappedData is! Map) {
        return null;
      }

      final sheetMap =
          Map<String, dynamic>.from(wrappedData);

      if (!_isValidSheetData(sheetMap)) {
        return null;
      }

      return JobSheetModel.fromJson(sheetMap);
    }

    // Handle direct API response.
    if (!_isValidSheetData(responseMap)) {
      return null;
    }

    return JobSheetModel.fromJson(responseMap);
  }

  @override
  Future<JobSheetEntity> submitJobSheet(
    JobSheetSubmission submission,
  ) async {
    if (submission.imagePaths.length > 5) {
      throw Exception('Maximum 5 images are allowed.');
    }

    // Validate sheet type before sending.
    if (submission.sheetType != 'work_confirmation' &&
        submission.sheetType != 'work_completion') {
      throw Exception(
        'Invalid sheet type: ${submission.sheetType}',
      );
    }

    final formData = FormData();

    // Sheet type
    formData.fields.add(
      MapEntry(
        'sheet_type',
        submission.sheetType,
      ),
    );

    // Work summary
    formData.fields.add(
      MapEntry(
        'work_summary',
        submission.workSummary,
      ),
    );

    // Additional notes
    if (submission.additionalNotes != null &&
        submission.additionalNotes!.trim().isNotEmpty) {
      formData.fields.add(
        MapEntry(
          'additional_notes',
          submission.additionalNotes!,
        ),
      );
    }

    // Materials used
    if (submission.materialsUsed != null &&
        submission.materialsUsed!.trim().isNotEmpty) {
      formData.fields.add(
        MapEntry(
          'materials_used',
          submission.materialsUsed!,
        ),
      );
    }

    // Images
    for (final imagePath in submission.imagePaths) {
      formData.files.add(
        MapEntry(
          'images',
          await MultipartFile.fromFile(
            imagePath,
            filename: _fileName(imagePath),
          ),
        ),
      );
    }

    // Audio
    if (submission.audioPath != null &&
        submission.audioPath!.isNotEmpty) {
      formData.files.add(
        MapEntry(
          'audio',
          await MultipartFile.fromFile(
            submission.audioPath!,
            filename: _fileName(submission.audioPath!),
          ),
        ),
      );
    }

    // Submit sheet.
    final response = await apiClient.post(
      ApiEndpoints.jobSheet(submission.jobId),
      queryParameters: {
        'sheet_type': submission.sheetType,
      },
      data: formData,
    );

    final responseMap = _asMap(response.data);

    final sheetData = responseMap['data'] ?? responseMap;

    if (sheetData is! Map) {
      throw Exception('Invalid Job Sheet response.');
    }

    final parsedData =
        Map<String, dynamic>.from(sheetData);

    if (!_isValidSheetData(parsedData)) {
      throw Exception('Invalid Job Sheet response.');
    }

    return JobSheetModel.fromJson(parsedData);
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  bool _isValidSheetData(
    Map<String, dynamic> data,
  ) {
    return data.containsKey('id') &&
        data['id'] != null &&
        data['id'].toString().trim().isNotEmpty;
  }

  String _fileName(String path) {
    return path.split('/').last.split('\\').last;
  }
}
