
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/core/network/network_providers.dart';

import '../../data/datasources/work_location_remote_data_source.dart';
import '../../data/repositories/work_location_repository_impl.dart';
import '../../domain/repositories/work_location_repository.dart';

import '../controllers/work_location_controller.dart';
import '../controllers/work_location_state.dart';

/// Remote Data Source
final workLocationRemoteDataSourceProvider =
    Provider<WorkLocationRemoteDataSource>((ref) {
  return WorkLocationRemoteDataSource(
    ref.read(apiClientProvider),
  );
});

/// Repository
final workLocationRepositoryProvider =
    Provider<WorkLocationRepository>((ref) {
  return WorkLocationRepositoryImpl(
    ref.read(workLocationRemoteDataSourceProvider),
  );
});

/// Get saved worker work location
final workLocationProvider =
    FutureProvider((ref) {
  return ref.read(workLocationRepositoryProvider).getWorkLocation();
});

final workLocationControllerProvider =
    NotifierProvider<WorkLocationController, WorkLocationState>(
  WorkLocationController.new,
);