import 'dart:io';

enum PostJobStatus { initial, submitting, success, failure }

class PostJobExistingImage {
  final String url;
  final String storagePath;
  final int sortOrder;

  const PostJobExistingImage({
    required this.url,
    required this.storagePath,
    required this.sortOrder,
  });

  PostJobExistingImage copyWith({
    String? url,
    String? storagePath,
    int? sortOrder,
  }) {
    return PostJobExistingImage(
      url: url ?? this.url,
      storagePath: storagePath ?? this.storagePath,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}

class PostJobState {
  final PostJobStatus status;
  final String? errorMessage;
  final int currentStep;
  final String? createdJobId;

  final List<String> selectedWorkerIds;
  final int activeWorkerCardIndex;
  final int createSessionId;
  final String? editingJobId;

  final String category;
  final String skill;

  final List<String> selectedSkillIds;
  final List<String> selectedSkillNames;

  final DateTime? selectedDate;
  final DateTime? selectedTime;
  final List<String> selectedSlotIds;

  final double? latitude;
  final double? longitude;
  final String? locationAddress;

  final String description;
  final File? voiceRecording;
  final String? existingAudioUrl;
  final String? existingAudioPath;
  final bool removeExistingAudio;

  final Duration recordingDuration;
  final bool isRecording;

  final List<File> images;

  final List<PostJobExistingImage> existingImages;

  final List<String> deletedImagePaths;

  const PostJobState({
    this.status = PostJobStatus.initial,
    this.errorMessage,
    this.currentStep = 0,
    this.createdJobId,
    this.selectedWorkerIds = const [],
    this.activeWorkerCardIndex = 0,
    this.createSessionId = 0,

    this.editingJobId,

    this.category = '',
    this.skill = '',
    this.selectedSkillIds = const [],
    this.selectedSkillNames = const [],

    this.selectedDate,
    this.selectedTime,
    this.selectedSlotIds = const [],

    this.latitude,
    this.longitude,
    this.locationAddress,

    this.description = '',

    this.voiceRecording,

    this.existingAudioUrl,
    this.existingAudioPath,
    this.removeExistingAudio = false,

    this.recordingDuration = Duration.zero,
    this.isRecording = false,

    this.images = const [],

    this.existingImages = const [],
    this.deletedImagePaths = const [],
  });

  bool get isEditMode => editingJobId != null;

  int get totalImageCount => existingImages.length + images.length;

  int get remainingImageSlots {
    final remaining = 2 - totalImageCount;
    return remaining < 0 ? 0 : remaining;
  }

  bool get canAddImage => totalImageCount < 2;

  bool get hasExistingAudio => existingAudioUrl != null && !removeExistingAudio;

  bool get hasAnyAudio => voiceRecording != null || hasExistingAudio;

  PostJobState copyWith({
    PostJobStatus? status,
    String? errorMessage,
    bool clearError = false,
    int? currentStep,
    String? createdJobId,
    bool clearCreatedJobId = false,
    List<String>? selectedWorkerIds,
    int? activeWorkerCardIndex,
    int? createSessionId,

    String? editingJobId,
    bool clearEditingJobId = false,

    String? category,
    String? skill,
    List<String>? selectedSkillIds,
    List<String>? selectedSkillNames,
    bool clearSelectedSkills = false,

    DateTime? selectedDate,
    DateTime? selectedTime,
    List<String>? selectedSlotIds,

    double? latitude,
    double? longitude,
    String? locationAddress,

    String? description,

    File? voiceRecording,
    bool clearVoiceRecording = false,

    String? existingAudioUrl,
    bool clearExistingAudioUrl = false,

    String? existingAudioPath,
    bool clearExistingAudioPath = false,

    bool? removeExistingAudio,

    Duration? recordingDuration,
    bool? isRecording,

    List<File>? images,

    List<PostJobExistingImage>? existingImages,

    List<String>? deletedImagePaths,
  }) {
    return PostJobState(
      status: status ?? this.status,

      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,

      currentStep: currentStep ?? this.currentStep,

      createdJobId: clearCreatedJobId
          ? null
          : createdJobId ?? this.createdJobId,

      selectedWorkerIds: selectedWorkerIds ?? this.selectedWorkerIds,

      activeWorkerCardIndex:
          activeWorkerCardIndex ?? this.activeWorkerCardIndex,

      createSessionId: createSessionId ?? this.createSessionId,

      editingJobId: clearEditingJobId
          ? null
          : editingJobId ?? this.editingJobId,

      category: category ?? this.category,
      skill: skill ?? this.skill,
      selectedSkillIds: clearSelectedSkills
          ? const []
          : selectedSkillIds ?? this.selectedSkillIds,

      selectedSkillNames: clearSelectedSkills
          ? const []
          : selectedSkillNames ?? this.selectedSkillNames,

      selectedDate: selectedDate ?? this.selectedDate,

      selectedTime: selectedTime ?? this.selectedTime,

      selectedSlotIds: selectedSlotIds ?? this.selectedSlotIds,

      latitude: latitude ?? this.latitude,

      longitude: longitude ?? this.longitude,

      locationAddress: locationAddress ?? this.locationAddress,

      description: description ?? this.description,

      voiceRecording: clearVoiceRecording
          ? null
          : voiceRecording ?? this.voiceRecording,

      existingAudioUrl: clearExistingAudioUrl
          ? null
          : existingAudioUrl ?? this.existingAudioUrl,

      existingAudioPath: clearExistingAudioPath
          ? null
          : existingAudioPath ?? this.existingAudioPath,

      removeExistingAudio: removeExistingAudio ?? this.removeExistingAudio,

      recordingDuration: recordingDuration ?? this.recordingDuration,

      isRecording: isRecording ?? this.isRecording,

      images: images ?? this.images,

      existingImages: existingImages ?? this.existingImages,

      deletedImagePaths: deletedImagePaths ?? this.deletedImagePaths,
    );
  }
}
