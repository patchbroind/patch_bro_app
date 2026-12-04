class WorkLocationEntity {
  final double? latitude;
  final double? longitude;
  final String? address;

  const WorkLocationEntity({
    this.latitude,
    this.longitude,
    this.address,
  });

  bool get isSelected {
    return latitude != null &&
        longitude != null &&
        address != null &&
        address!.trim().isNotEmpty;
  }
}