
import 'dart:convert';

import 'package:patch_bro/features/profile/domain/entities/profile_location.dart';

class WorkerPersonalInformationEntity {
  const WorkerPersonalInformationEntity({
    required this.name,
    required this.phone,
    required this.address1,
    required this.address2,
    required this.pinCode,
    required this.state,
    required this.locationAddress,
    this.location,
  });

  final String name;
  final String phone;
  final String address1;
  final String address2;
  final String pinCode;
  final String state;
  final String locationAddress;
  final ProfileLocation? location;

  factory WorkerPersonalInformationEntity.fromMap(
    Map<String, dynamic> map,
  ) {
    final locationAddress =
        map['location_address']?.toString() ?? '';

    final state = map['state']?.toString() ?? '';
    final pinCode = map['pin_code']?.toString() ?? '';

    // The profile API stores latitude and longitude separately.
    final latitude = _toDouble(map['latitude']);
    final longitude = _toDouble(map['longitude']);

    // First try the location geometry/object, then fall back
    // to the latitude and longitude fields.
    final location = _parseLocation(
          map['location'],
          locationAddress,
          state,
          pinCode,
        ) ??
        _createLocation(
          latitude: latitude,
          longitude: longitude,
          address: locationAddress,
          state: state,
          pinCode: pinCode,
        );

    return WorkerPersonalInformationEntity(
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      address1: map['address_1']?.toString() ?? '',
      address2: map['address_2']?.toString() ?? '',
      pinCode: pinCode,
      state: state,
      locationAddress: locationAddress,
      location: location,
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString());
  }

  static ProfileLocation? _createLocation({
    required double? latitude,
    required double? longitude,
    required String address,
    required String state,
    required String pinCode,
  }) {
    if (latitude == null || longitude == null) {
      return null;
    }

    // Validate geographic coordinates.
    if (latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }

    return ProfileLocation(
      latitude: latitude,
      longitude: longitude,
      address: address,
      state: state,
      postCode: pinCode,
    );
  }

  static ProfileLocation? _parseLocation(
    dynamic value,
    String address,
    String state,
    String pinCode,
  ) {
    try {
      dynamic parsed = value;

      if (parsed is String) {
        final trimmed = parsed.trim();

        if (trimmed.startsWith('{')) {
          parsed = jsonDecode(trimmed);
        } else {
          // PostGIS POINT format:
          // POINT(longitude latitude)
          final match = RegExp(
            r'POINT\s*\(\s*(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s*\)',
            caseSensitive: false,
          ).firstMatch(trimmed);

          if (match != null) {
            final longitude = double.parse(match.group(1)!);
            final latitude = double.parse(match.group(2)!);

            return _createLocation(
              latitude: latitude,
              longitude: longitude,
              address: address,
              state: state,
              pinCode: pinCode,
            );
          }
        }
      }

      if (parsed is Map) {
        final coordinates = parsed['coordinates'];

        if (coordinates is List && coordinates.length >= 2) {
          final longitude = _toDouble(coordinates[0]);
          final latitude = _toDouble(coordinates[1]);

          return _createLocation(
            latitude: latitude,
            longitude: longitude,
            address: address,
            state: state,
            pinCode: pinCode,
          );
        }

        // Also support a GeoJSON-like object with
        // latitude/longitude properties.
        final latitude = _toDouble(parsed['latitude']);
        final longitude = _toDouble(parsed['longitude']);

        return _createLocation(
          latitude: latitude,
          longitude: longitude,
          address: address,
          state: state,
          pinCode: pinCode,
        );
      }
    } catch (_) {
      // Fall back to the separate latitude/longitude fields.
    }

    return null;
  }
}