
import 'package:patch_bro/features/employer/home/domain/entities/category_entity.dart';
import 'package:patch_bro/shared/skills/data/datasources/skills_remote_data_source.dart';
import 'package:patch_bro/shared/skills/domain/repositories/skill_repository.dart';

import '../../domain/entities/skill_entity.dart';

class SkillRepositoryImpl implements SkillRepository {
  const SkillRepositoryImpl(this._remoteDataSource);

  final SkillRemoteDataSource _remoteDataSource;

  @override
  Future<List<CategoryEntity>> getCategories() async {
    return _remoteDataSource.getCategories();
  }

  @override
  Future<List<SkillEntity>> getSkillsByCategory(
    String categoryId,
  ) async {
    return _remoteDataSource.getSkillsByCategory(categoryId);
  }
}
