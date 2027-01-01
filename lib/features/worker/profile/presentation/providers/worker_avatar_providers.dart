import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:patch_bro/features/auth/presentation/providers/auth_providers.dart';
import 'package:patch_bro/features/worker/profile/data/datasource/worker_avatar_remote_data_source.dart';
import 'package:patch_bro/features/worker/profile/data/repository/worker_avatar_repository_impl.dart';
import 'package:patch_bro/features/worker/profile/domain/repository/worker_avatar_repository.dart';

import '../controllers/worker_avatar_controller.dart';
import '../controllers/worker_avatar_state.dart';

final workerAvatarRemoteDataSourceProvider =
    Provider<WorkerAvatarRemoteDataSource>((ref) {
      return WorkerAvatarRemoteDataSource(ref.read(supabaseClientProvider));
    });

final workerAvatarRepositoryProvider = Provider<WorkerAvatarRepository>((ref) {
  return WorkerAvatarRepositoryImpl(
    ref.read(workerAvatarRemoteDataSourceProvider),
  );
});

final workerAvatarControllerProvider =
    NotifierProvider<WorkerAvatarController, WorkerAvatarState>(
      WorkerAvatarController.new,
    );
