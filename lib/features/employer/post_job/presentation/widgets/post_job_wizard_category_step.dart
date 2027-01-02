
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/features/shared/skills/domain/entities/category_entity.dart';
import 'package:patch_bro/features/shared/skills/domain/entities/skill_entity.dart';
import 'package:patch_bro/features/employer/post_job/presentation/widgets/post_job_category_skill_fields.dart';
import 'package:patch_bro/features/employer/post_job/presentation/widgets/post_job_section.dart';

class PostJobWizardCategoryStep extends StatelessWidget {
  const PostJobWizardCategoryStep({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.categoryValueNotifier,
    required this.selectedSkillIds,
    required this.selectedSkillNames,
    required this.onCategoryChanged,
    required this.onSkillsChanged,
  });

  final List<CategoryEntity> categories;
  final String selectedCategory;
  final ValueNotifier<String?> categoryValueNotifier;
  final List<String> selectedSkillIds;
  final List<String> selectedSkillNames;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<List<SkillEntity>> onSkillsChanged;

  @override
  Widget build(BuildContext context) {
    return PostJobSection(
      title: 'Category and required skills',
      subtitle: 'Choose the work type and the skills you need.',
      child: PostJobCategorySkillFields(
        categories: categories,
        selectedCategory: selectedCategory,
        categoryValueNotifier: categoryValueNotifier,
        selectedSkillIds: selectedSkillIds,
        selectedSkillNames: selectedSkillNames,
        onCategoryChanged: onCategoryChanged,
        onSkillsChanged: onSkillsChanged,
        retainLegacyCategory: false,
      ),
    );
  }
}
