
import '../../domain/entities/worker_elite_progress_entity.dart';
import '../../domain/repository/worker_elite_progress_repository.dart';
import '../datasource/worker_elite_progress_remote_data_source.dart';

class WorkerEliteProgressRepositoryImpl
    implements WorkerEliteProgressRepository {
  WorkerEliteProgressRepositoryImpl(this._remoteDataSource);

  final WorkerEliteProgressRemoteDataSource _remoteDataSource;

  @override
  Future<WorkerEliteProgressEntity> getProgress() async {
    final model = await _remoteDataSource.getProgress();

    return model.toEntity();
  }
}
