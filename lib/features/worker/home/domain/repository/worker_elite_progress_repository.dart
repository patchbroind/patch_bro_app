
import '../entities/worker_elite_progress_entity.dart';

abstract interface class WorkerEliteProgressRepository {
  Future<WorkerEliteProgressEntity> getProgress();
}
