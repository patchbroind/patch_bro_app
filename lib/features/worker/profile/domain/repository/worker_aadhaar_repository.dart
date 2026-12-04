
import 'package:image_picker/image_picker.dart';

import '../entities/worker_aadhaar_verification_entity.dart';

abstract interface class WorkerAadhaarRepository {
  Future<WorkerAadhaarVerificationEntity>
  getVerificationStatus();

  Future<WorkerAadhaarVerificationEntity> submitAadhaar({
    required XFile frontImage,
    required XFile backImage,
  });
}
