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

  factory WorkerPersonalInformationEntity.fromMap(Map<String, dynamic> map) {
    final locationAddress = map['location_address']?.toString() ?? '';

    final locationData = map['location'];

    final parsedLocation = _parseLocation(locationData, map: map, address: locationAddress);

    return WorkerPersonalInformationEntity(
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      address1: map['address_1']?.toString() ?? '',
      address2: map['address_2']?.toString() ?? '',
      pinCode: map['pin_code']?.toString() ?? '',
      state: map['state']?.toString() ?? '',
      locationAddress: locationAddress,
      location: parsedLocation,
    );
  }

  static ProfileLocation? _parseLocation(
    dynamic value, {
    required Map<String, dynamic> map,
    required String address,
  }) {
    dynamic parsed = value;

    try {
      // Handle JSON stored as a string.
      if (parsed is String) {
        final trimmed = parsed.trim();

        if (trimmed.startsWith('{')) {
          parsed = jsonDecode(trimmed);
        } else {
          // Handle PostGIS POINT(longitude latitude).
          final match = RegExp(
            r'POINT\s*\(\s*(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s*\)',
            caseSensitive: false,
          ).firstMatch(trimmed);

          if (match != null) {
            return _buildLocation(
              latitude: match.group(2),
              longitude: match.group(1),
              address: address,
              map: map,
            );
          }
        }
      }

      // Handle GeoJSON or a location map.
      if (parsed is Map) {
        final coordinates = parsed['coordinates'];

        if (coordinates is List && coordinates.length >= 2) {
          // GeoJSON uses [longitude, latitude].
          final result = _buildLocation(
            longitude: coordinates[0],
            latitude: coordinates[1],
            address: address,
            map: map,
            locationData: Map<String, dynamic>.from(parsed),
          );

          if (result != null) return result;
        }

        final result = _buildLocation(
          latitude: parsed['latitude'] ?? parsed['lat'],
          longitude: parsed['longitude'] ?? parsed['lng'] ?? parsed['lon'],
          address: address,
          map: map,
          locationData: Map<String, dynamic>.from(parsed),
        );

        if (result != null) return result;
      }
    } catch (_) {
      // Try the separate latitude and longitude fields below.
    }

    // IMPORTANT:
    // Profile API saves latitude and longitude as separate fields.
    // The old implementation did not read these fields.
    return _buildLocation(
      latitude: map['latitude'] ?? map['location_latitude'] ?? map['work_location_latitude'],
      longitude: map['longitude'] ?? map['location_longitude'] ?? map['work_location_longitude'],
      address: address,
      map: map,
    );
  }

  static ProfileLocation? _buildLocation({
    required dynamic latitude,
    required dynamic longitude,
    required String address,
    required Map<String, dynamic> map,
    Map<String, dynamic>? locationData,
  }) {
    final lat = _toDouble(latitude);
    final lng = _toDouble(longitude);

    if (lat == null || lng == null) return null;

    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      return null;
    }

    final data = locationData ?? map;

    return ProfileLocation(
      latitude: lat,
      longitude: lng,
      address:
          _firstNonEmpty([data['formatted_address'], data['address'], address]) ??
          'Selected location',
      city: _firstNonEmpty([data['city'], data['place_name'], data['locality'], data['town']]),
      district: _firstNonEmpty([data['district'], data['county']]),
      state: _firstNonEmpty([
        data['location_state'],
        data['state_name'],
        map['location_state'],
        map['location_state_name'],
      ]),
      postCode: _firstNonEmpty([data['postcode'], data['postal_code'], map['location_postcode']]),
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;

    if (value is num) return value.toDouble();

    return double.tryParse(value.toString());
  }

  static String? _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final text = value?.toString().trim();

      if (text != null && text.isNotEmpty) {
        return text;
      }
    }

    return null;
  }
}
