
import '../../domain/entities/skill_entity.dart';

class SkillModel extends SkillEntity {
  const SkillModel({
    required super.id,
    required super.categoryId,
    required super.name,
    super.code,
    super.description,
    super.baseHourlyRate,
    super.isActive,
  });

  factory SkillModel.fromJson(Map<String, dynamic> json) {
    return SkillModel(
      id: json['id']?.toString() ?? '',
      categoryId: json['category_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString(),
      description: json['description']?.toString(),
      baseHourlyRate:
          (json['base_hourly_rate'] as num?)?.toDouble(),
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}
