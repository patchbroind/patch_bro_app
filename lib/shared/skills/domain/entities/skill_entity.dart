
class SkillEntity {
  const SkillEntity({
    required this.id,
    required this.categoryId,
    required this.name,
    this.code,
    this.description,
    this.baseHourlyRate,
    this.isActive = true,
  });

  final String id;
  final String categoryId;
  final String name;
  final String? code;
  final String? description;
  final double? baseHourlyRate;
  final bool isActive;
}
