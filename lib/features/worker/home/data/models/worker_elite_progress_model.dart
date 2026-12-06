
import '../../domain/entities/worker_elite_progress_entity.dart';

class WorkerEliteProgressModel {
  const WorkerEliteProgressModel({
    required this.completedJobs,
    required this.targetJobs,
    required this.remainingJobs,
    required this.isElite,
    required this.isEnabled,
  });

  final int completedJobs;
  final int targetJobs;
  final int remainingJobs;
  final bool isElite;
  final bool isEnabled;

  factory WorkerEliteProgressModel.fromMap(
    Map<String, dynamic> map,
  ) {
    return WorkerEliteProgressModel(
      completedJobs: _parseInt(map['completed_jobs']),
      targetJobs: _parseInt(map['target_jobs']),
      remainingJobs: _parseInt(map['remaining_jobs']),
      isElite: map['is_elite'] == true,
      isEnabled: map['is_enabled'] == true,
    );
  }

  WorkerEliteProgressEntity toEntity() {
    return WorkerEliteProgressEntity(
      completedJobs: completedJobs,
      targetJobs: targetJobs,
      remainingJobs: remainingJobs,
      isElite: isElite,
      isEnabled: isEnabled,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;

    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
