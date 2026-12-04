import '../../domain/entities/work_location_entity.dart';
import '../../domain/repositories/work_location_repository.dart';
import '../datasources/work_location_remote_data_source.dart';

class WorkLocationRepositoryImpl implements WorkLocationRepository {
  WorkLocationRepositoryImpl(this._remoteDataSource);

  final WorkLocationRemoteDataSource _remoteDataSource;

  @override
  Future<WorkLocationEntity> getWorkLocation() async {
    final model = await _remoteDataSource.getWorkLocation();

    return model.toEntity();
  }

  @override
  Future<WorkLocationEntity> saveWorkLocation({
    required double latitude,
    required double longitude,
    required String address,
  }) async {
    return _remoteDataSource
        .saveWorkLocation(
          latitude: latitude,
          longitude: longitude,
          address: address,
        )
        .then((model) => model.toEntity());
  }
}