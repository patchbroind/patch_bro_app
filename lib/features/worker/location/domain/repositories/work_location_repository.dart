import '../entities/work_location_entity.dart';

abstract class WorkLocationRepository {
  /// Fetch the worker's currently saved work location.
  Future<WorkLocationEntity> getWorkLocation();

  /// Save/update the worker's work location.
  Future<WorkLocationEntity> saveWorkLocation({
    required double latitude,
    required double longitude,
    required String address,
  });
}