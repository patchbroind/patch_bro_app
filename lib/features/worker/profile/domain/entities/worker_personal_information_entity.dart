
import 'dart:convert';
import 'dart:typed_data';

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
    this.email = ''
  });

  final String name;
  final String phone;
  final String address1;
  final String address2;
  final String pinCode;
  final String state;
  final String locationAddress;
  final ProfileLocation? location;
  final String email;

  factory WorkerPersonalInformationEntity.fromMap(
    Map<String, dynamic> map,
  ) {
    final locationAddress =
        map['location_address']?.toString() ?? '';

    final parsedLocation = _parseLocation(
      map['location'],
      map: map,
      address: locationAddress,
    );

    return WorkerPersonalInformationEntity(
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      address1: map['address_1']?.toString() ?? '',
      address2: map['address_2']?.toString() ?? '',
      pinCode: map['pin_code']?.toString() ?? '',
      state: map['state']?.toString() ?? '',
      locationAddress: locationAddress,
      location: parsedLocation,
      email: map['email']?.toString() ?? '',
    );
  }

  static ProfileLocation? _parseLocation(
    dynamic value, {
    required Map<String, dynamic> map,
    required String address,
  }) {
    dynamic parsed = value;

    try {
      if (parsed is String) {
        final trimmed = parsed.trim();

        // Handle PostGIS EWKB hexadecimal representation.
        final ewkbLocation = _parseEwkbPoint(trimmed);

        if (ewkbLocation != null) {
          return _buildLocation(
            latitude: ewkbLocation.latitude,
            longitude: ewkbLocation.longitude,
            address: address,
            map: map,
          );
        }

        // Handle JSON stored as a string.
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
          longitude: parsed['longitude'] ??
              parsed['lng'] ??
              parsed['lon'],
          address: address,
          map: map,
          locationData: Map<String, dynamic>.from(parsed),
        );

        if (result != null) return result;
      }
    } catch (_) {
      // Try separate latitude and longitude fields below.
    }

    // Fallback for APIs returning separate coordinate fields.
    return _buildLocation(
      latitude: map['latitude'] ??
          map['location_latitude'] ??
          map['work_location_latitude'],
      longitude: map['longitude'] ??
          map['location_longitude'] ??
          map['work_location_longitude'],
      address: address,
      map: map,
    );
  }

  /// Parses a PostGIS EWKB hexadecimal POINT.
  ///
  /// Supports little-endian and big-endian EWKB.
  /// Coordinates are returned as:
  /// X = longitude
  /// Y = latitude
  static _EwkbPoint? _parseEwkbPoint(String value) {
    try {
      final hex = value.startsWith(r'\x')
          ? value.substring(2)
          : value;

      // EWKB hex must contain complete bytes.
      if (hex.isEmpty ||
          hex.length.isOdd ||
          !RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) {
        return null;
      }

      final bytes = Uint8List.fromList(
        List<int>.generate(
          hex.length ~/ 2,
          (index) => int.parse(
            hex.substring(index * 2, index * 2 + 2),
            radix: 16,
          ),
        ),
      );

      if (bytes.length < 21) return null;

      // Byte order:
      // 0 = Big Endian
      // 1 = Little Endian
      final byteOrder = bytes[0];

      if (byteOrder != 0 && byteOrder != 1) {
        return null;
      }

      final endian = byteOrder == 1
          ? Endian.little
          : Endian.big;

      final header = ByteData.sublistView(bytes);

      final geometryType = header.getUint32(1, endian);

      // EWKB flags.
      // const hasZFlag = 0x80000000;
      // const hasMFlag = 0x40000000;
      const hasSridFlag = 0x20000000;

      final hasSrid = (geometryType & hasSridFlag) != 0;

      // Remove EWKB flags to obtain the geometry type.
      final baseType = geometryType & 0x0FFFFFFF;

      // We only expect a POINT geometry.
      if (baseType != 1) return null;

      // Standard EWKB header is 5 bytes.
      // If SRID is present, it occupies another 4 bytes.
      var coordinateOffset = 5;

      if (hasSrid) {
        final srid = header.getUint32(
          coordinateOffset,
          endian,
        );

        coordinateOffset += 4;

        // Your profile uses WGS 84.
        if (srid != 4326) return null;
      }

      // First two coordinates are always X and Y.
      final requiredLength = coordinateOffset + 16;

      if (bytes.length < requiredLength) {
        return null;
      }

      final longitude = header.getFloat64(
        coordinateOffset,
        endian,
      );

      final latitude = header.getFloat64(
        coordinateOffset + 8,
        endian,
      );

      if (!longitude.isFinite || !latitude.isFinite) {
        return null;
      }

      if (latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        return null;
      }

      return _EwkbPoint(
        latitude: latitude,
        longitude: longitude,
      );
    } catch (_) {
      return null;
    }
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

    if (lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180) {
      return null;
    }

    final data = locationData ?? map;

    return ProfileLocation(
      latitude: lat,
      longitude: lng,
      address: _firstNonEmpty([
            data['formatted_address'],
            data['address'],
            address,
          ]) ??
          'Selected location',
      city: _firstNonEmpty([
        data['city'],
        data['place_name'],
        data['locality'],
        data['town'],
      ]),
      district: _firstNonEmpty([
        data['district'],
        data['county'],
      ]),
      state: _firstNonEmpty([
        data['location_state'],
        data['state_name'],
        map['location_state'],
        map['location_state_name'],
      ]),
      postCode: _firstNonEmpty([
        data['postcode'],
        data['postal_code'],
        map['location_postcode'],
      ]),
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      return value.toDouble();
    }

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

class _EwkbPoint {
  const _EwkbPoint({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;
}
