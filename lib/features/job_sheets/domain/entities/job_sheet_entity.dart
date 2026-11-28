class JobSheetMediaEntity {
  const JobSheetMediaEntity({
    required this.mediaType,
    required this.url,
    this.mimeType,
    this.fileSize,
    this.sortOrder = 0,
  });

  final String mediaType;
  final String url;
  final String? mimeType;
  final int? fileSize;
  final int sortOrder;
}

class JobSheetEntity {
  const JobSheetEntity({
    required this.id,
    required this.jobId,
    required this.workerId,
    required this.employerId,
    required this.workSummary,
    required this.submittedAt,
    required this.workerName,
    required this.originalJob,
    required this.originalMedia,
    required this.workerImages,
    this.additionalNotes,
    this.materialsUsed,
    this.workerAudio,

    // New workflow fields
    this.sheetType = 'work_confirmation',
    this.confirmationStatus = 'pending',
    this.employerResponse,
    this.confirmedBy,
    this.confirmedAt,
    this.version = 1,
  });

  final String id;
  final String jobId;
  final String workerId;
  final String employerId;
  final String workSummary;
  final String? additionalNotes;
  final String? materialsUsed;
  final DateTime submittedAt;
  final String workerName;

  /// Original job details and attachments, preserved by the backend.
  final Map<String, dynamic> originalJob;

  final List<JobSheetMediaEntity> originalMedia;
  final List<JobSheetMediaEntity> workerImages;
  final JobSheetMediaEntity? workerAudio;

  /// work_confirmation or work_completion
  final String sheetType;

  /// pending, confirmed, changes_requested
  final String confirmationStatus;

  /// Employer's review message or reason for requesting changes.
  final String? employerResponse;

  final String? confirmedBy;
  final DateTime? confirmedAt;

  /// Submission revision/version.
  final int version;

  bool get isWorkConfirmation => sheetType == 'work_confirmation';

  bool get isWorkCompletion => sheetType == 'work_completion';

  bool get isPending => confirmationStatus == 'pending';

  bool get isConfirmed => confirmationStatus == 'confirmed';

  bool get changesRequested => confirmationStatus == 'changes_requested';
}

/// Input required when the worker submits a Job Sheet.
class JobSheetSubmission {
  const JobSheetSubmission({
    required this.jobId,
    required this.workSummary,
    this.sheetType = 'work_confirmation',
    this.additionalNotes,
    this.materialsUsed,
    this.imagePaths = const [],
    this.audioPath,
  });

  final String jobId;
  final String workSummary;

  /// work_confirmation or work_completion
  final String sheetType;

  final String? additionalNotes;
  final String? materialsUsed;
  final List<String> imagePaths;
  final String? audioPath;
}