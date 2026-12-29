
import '../../domain/entities/chat_conversation.dart';

class ChatConversationModel extends ChatConversation {
  const ChatConversationModel({
    required super.id,
    required super.jobId,
    required super.employerId,
    required super.workerId,
    required super.status,
    required super.createdAt,
    super.closedReason,
    super.closedAt,
  });

  factory ChatConversationModel.fromJson(Map<String, dynamic> json) {
    return ChatConversationModel(
      id: json['id'] as String,
      jobId: json['job_id'] as String,
      employerId: json['employer_id'] as String,
      workerId: json['worker_id'] as String,
      status: ChatConversationStatus.fromValue(
        json['status'] as String? ?? 'closed',
      ),
      closedReason: ChatClosedReason.fromValue(
        json['closed_reason'] as String?,
      ),
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      closedAt: json['closed_at'] == null
          ? null
          : DateTime.parse(json['closed_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'job_id': jobId,
      'employer_id': employerId,
      'worker_id': workerId,
      'status': status.name,
      'closed_reason': closedReason?.databaseValue,
      'created_at': createdAt.toUtc().toIso8601String(),
      'closed_at': closedAt?.toUtc().toIso8601String(),
    };
  }
}
