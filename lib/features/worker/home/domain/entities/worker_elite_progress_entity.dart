
import 'package:flutter/foundation.dart';

@immutable
class WorkerEliteProgressEntity {
  const WorkerEliteProgressEntity({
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

  double get progress {
    if (targetJobs <= 0) return 0;

    return (completedJobs / targetJobs).clamp(0.0, 1.0);
  }

  bool get hasReachedTarget => isEnabled && isElite;
}
