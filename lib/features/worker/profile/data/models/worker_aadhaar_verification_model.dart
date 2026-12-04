
import '../../domain/entities/worker_aadhaar_verification_entity.dart';

class WorkerAadhaarVerificationModel
    extends WorkerAadhaarVerificationEntity {
  const WorkerAadhaarVerificationModel({
    required super.status,
    super.rejectionReason,
    super.createdAt,
    super.updatedAt,
    super.reviewedAt,
  });

  factory WorkerAadhaarVerificationModel.fromMap(
    Map<String, dynamic> map,
  ) {
    return WorkerAadhaarVerificationModel(
      status: map['status']?.toString() ?? 'not_submitted',
      rejectionReason: map['rejection_reason']?.toString(),
      createdAt: _parseDate(map['created_at']),
      updatedAt: _parseDate(map['updated_at']),
      reviewedAt: _parseDate(map['reviewed_at']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    return DateTime.tryParse(value.toString());
  }
}
