
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/core/network/network_providers.dart';
import 'package:patch_bro/features/employer/home/domain/entities/category_entity.dart';
import 'package:patch_bro/shared/skills/data/datasources/skills_remote_data_source.dart';
import 'package:patch_bro/shared/skills/data/repositories/skill_repository_impl.dart';
import 'package:patch_bro/shared/skills/domain/repositories/skill_repository.dart';

import '../../domain/entities/skill_entity.dart';

final skillRemoteDataSourceProvider =
    Provider<SkillRemoteDataSource>((ref) {
  return SkillRemoteDataSource(
    ref.read(apiClientProvider),
  );
});

final skillRepositoryProvider =
    Provider<SkillRepository>((ref) {
  return SkillRepositoryImpl(
    ref.read(skillRemoteDataSourceProvider),
  );
});

final categoriesProvider =
    FutureProvider<List<CategoryEntity>>((ref) {
  return ref
      .read(skillRepositoryProvider)
      .getCategories();
});

final skillsByCategoryProvider =
    FutureProvider.family<List<SkillEntity>, String>(
  (ref, categoryId) {
    return ref
        .read(skillRepositoryProvider)
        .getSkillsByCategory(categoryId);
  },
);
