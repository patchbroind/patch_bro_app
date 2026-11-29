import 'package:patch_bro/core/network/api_client.dart';
import 'package:patch_bro/core/network/api_endpoinds.dart';

abstract interface class JobSheetReviewRemoteDataSource {
  Future<void> reviewJobSheet({
    required String jobId,
    required String sheetType,
    required String action,
    String? message,
  });
}

class JobSheetReviewRemoteDataSourceImpl
    implements JobSheetReviewRemoteDataSource {
  JobSheetReviewRemoteDataSourceImpl({
    required this._apiClient,
  });

  final ApiClient _apiClient;

  @override
Future<void> reviewJobSheet({
  required String jobId,
  required String sheetType,
  required String action,
  String? message,
}) async {
  await _apiClient.patch(
    ApiEndpoints.jobSheetConfirmation(jobId),
    data: {
      'sheet_type': sheetType,
      'action': action,
      'message': message,
    },
  );
}
}