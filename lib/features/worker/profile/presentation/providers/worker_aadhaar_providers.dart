import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:patch_bro/core/network/network_providers.dart';

import '../../data/datasource/worker_aadhaar_remote_data_source.dart';
import '../../data/repository/worker_aadhaar_repository_impl.dart';
import '../../domain/repository/worker_aadhaar_repository.dart';

import '../controllers/worker_aadhaar_controller.dart';
import '../controllers/worker_aadhaar_state.dart';

final workerAadhaarRemoteDataSourceProvider =
    Provider<WorkerAadhaarRemoteDataSource>((ref) {
      return WorkerAadhaarRemoteDataSource(ref.read(apiClientProvider));
    });

final workerAadhaarRepositoryProvider = Provider<WorkerAadhaarRepository>((
  ref,
) {
  return WorkerAadhaarRepositoryImpl(
    ref.read(workerAadhaarRemoteDataSourceProvider),
  );
});

final workerAadhaarControllerProvider =
    NotifierProvider<WorkerAadhaarController, WorkerAadhaarState>(
      WorkerAadhaarController.new,
    );
