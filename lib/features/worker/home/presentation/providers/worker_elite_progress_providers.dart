
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/core/network/network_providers.dart';

import '../../data/datasource/worker_elite_progress_remote_data_source.dart';
import '../../data/repository/worker_elite_progress_repository_impl.dart';
import '../../domain/entities/worker_elite_progress_entity.dart';
import '../../domain/repository/worker_elite_progress_repository.dart';

final workerEliteProgressRemoteDataSourceProvider =
    Provider<WorkerEliteProgressRemoteDataSource>((ref) {
  return WorkerEliteProgressRemoteDataSource(
    ref.read(apiClientProvider),
  );
});

final workerEliteProgressRepositoryProvider =
    Provider<WorkerEliteProgressRepository>((ref) {
  return WorkerEliteProgressRepositoryImpl(
    ref.read(workerEliteProgressRemoteDataSourceProvider),
  );
});

final workerEliteProgressProvider =
    FutureProvider<WorkerEliteProgressEntity>((ref) async {
  final repository = ref.read(
    workerEliteProgressRepositoryProvider,
  );

  return repository.getProgress();
});
