
enum ChatConversationStatus {
  active,
  closed;

  static ChatConversationStatus fromValue(String value) {
    return ChatConversationStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => ChatConversationStatus.closed,
    );
  }
}

enum ChatClosedReason {
  completed,
  cancelled,
  expired,
  reassigned,
  unassigned,
  jobInactive;

  static ChatClosedReason? fromValue(String? value) {
    if (value == null) return null;

    return ChatClosedReason.values.cast<ChatClosedReason?>().firstWhere(
      (reason) => reason!.databaseValue == value,
      orElse: () => null,
    );
  }

  String get databaseValue {
    switch (this) {
      case ChatClosedReason.jobInactive:
        return 'job_inactive';
      default:
        return name;
    }
  }
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.jobId,
    required this.employerId,
    required this.workerId,
    required this.status,
    required this.createdAt,
    this.closedReason,
    this.closedAt,
  });

  final String id;
  final String jobId;
  final String employerId;
  final String workerId;
  final ChatConversationStatus status;
  final ChatClosedReason? closedReason;
  final DateTime createdAt;
  final DateTime? closedAt;

  bool get isActive => status == ChatConversationStatus.active;

  bool get isClosed => status == ChatConversationStatus.closed;

  bool isParticipant(String userId) {
    return userId == employerId || userId == workerId;
  }

  String getOtherParticipantId(String currentUserId) {
    if (currentUserId == employerId) return workerId;
    if (currentUserId == workerId) return employerId;

    throw ArgumentError('User is not a participant in this conversation.');
  }
}
