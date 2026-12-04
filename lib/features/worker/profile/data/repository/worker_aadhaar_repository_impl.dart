
import 'package:image_picker/image_picker.dart';

import '../../domain/entities/worker_aadhaar_verification_entity.dart';
import '../../domain/repository/worker_aadhaar_repository.dart';
import '../datasource/worker_aadhaar_remote_data_source.dart';

class WorkerAadhaarRepositoryImpl
    implements WorkerAadhaarRepository {
  WorkerAadhaarRepositoryImpl(this._remoteDataSource);

  final WorkerAadhaarRemoteDataSource _remoteDataSource;

  @override
  Future<WorkerAadhaarVerificationEntity> getVerificationStatus() {
    return _remoteDataSource.getVerificationStatus();
  }

  @override
  Future<WorkerAadhaarVerificationEntity> submitAadhaar({
    required XFile frontImage,
    required XFile backImage,
  }) {
    return _remoteDataSource.submitAadhaar(
      frontImage: frontImage,
      backImage: backImage,
    );
  }
}
