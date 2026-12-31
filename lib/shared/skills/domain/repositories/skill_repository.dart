
import 'package:patch_bro/features/employer/home/domain/entities/category_entity.dart';

import '../entities/skill_entity.dart';

abstract interface class SkillRepository {
  Future<List<CategoryEntity>> getCategories();

  Future<List<SkillEntity>> getSkillsByCategory(
    String categoryId,
  );
}
