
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

    final location = _parseLocation(
      map['location'],
      locationAddress,
      state,
      pinCode,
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
          final match = RegExp(
            r'POINT\s*\(\s*(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s*\)',
            caseSensitive: false,
          ).firstMatch(trimmed);

          if (match != null) {
            final longitude = double.parse(match.group(1)!);
            final latitude = double.parse(match.group(2)!);

            return ProfileLocation(
              latitude: latitude,
              longitude: longitude,
              address: address,
              state: state,
              postCode: pinCode,
            );
          }
        }
      }

      if (parsed is Map) {
        final coordinates = parsed['coordinates'];

        if (coordinates is List && coordinates.length >= 2) {
          final longitude = double.tryParse(
            coordinates[0].toString(),
          );

          final latitude = double.tryParse(
            coordinates[1].toString(),
          );

          if (latitude != null && longitude != null) {
            return ProfileLocation(
              latitude: latitude,
              longitude: longitude,
              address: address,
              state: state,
              postCode: pinCode,
            );
          }
        }
      }
    } catch (_) {
      // Location can be selected again if the API format
      // cannot be decoded.
    }

    return null;
  }
}
