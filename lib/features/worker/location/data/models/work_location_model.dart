import '../../domain/entities/work_location_entity.dart';

class WorkLocationModel extends WorkLocationEntity {
  const WorkLocationModel({
    super.latitude,
    super.longitude,
    super.address,
  });

  factory WorkLocationModel.fromJson(Map<String, dynamic> json) {
    return WorkLocationModel(
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      address: json['address'] as String?,
    );
  }

  factory WorkLocationModel.fromEntity(WorkLocationEntity entity) {
    return WorkLocationModel(
      latitude: entity.latitude,
      longitude: entity.longitude,
      address: entity.address,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
    };
  }

  WorkLocationEntity toEntity() {
    return WorkLocationEntity(
      latitude: latitude,
      longitude: longitude,
      address: address,
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;

    if (value is double) return value;
    if (value is int) return value.toDouble();

    return double.tryParse(value.toString());
  }
}