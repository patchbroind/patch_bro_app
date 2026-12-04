
class WorkerAadhaarVerificationEntity {
  const WorkerAadhaarVerificationEntity({
    required this.status,
    this.rejectionReason,
    this.createdAt,
    this.updatedAt,
    this.reviewedAt,
  });

  final String status;
  final String? rejectionReason;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? reviewedAt;

  bool get isNotSubmitted => status == 'not_submitted';

  bool get isPending => status == 'pending';

  bool get isVerified => status == 'verified';

  bool get isRejected => status == 'rejected';

  factory WorkerAadhaarVerificationEntity.notSubmitted() {
    return const WorkerAadhaarVerificationEntity(
      status: 'not_submitted',
    );
  }
}
