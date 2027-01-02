import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/app_colors.dart';
import 'package:patch_bro/features/shared/skills/domain/entities/category_entity.dart';
import 'package:patch_bro/features/shared/skills/domain/entities/skill_entity.dart';
import 'package:patch_bro/features/shared/skills/presentation/providers/skillproviders.dart';

class PostJobCategorySkillFields extends ConsumerWidget {
  const PostJobCategorySkillFields({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.categoryValueNotifier,
    required this.selectedSkillIds,
    required this.selectedSkillNames,
    required this.onCategoryChanged,
    required this.onSkillsChanged,
    this.categoryHintText = 'Select job category',
    this.validateCategory = false,
    this.retainLegacyCategory = true,
  });

  final List<CategoryEntity> categories;
  final String selectedCategory;
  final ValueNotifier<String?> categoryValueNotifier;
  final List<String> selectedSkillIds;
  final List<String> selectedSkillNames;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<List<SkillEntity>> onSkillsChanged;
  final String categoryHintText;
  final bool validateCategory;
  final bool retainLegacyCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryNames = categories
        .where((category) => category.isActive)
        .map((category) => category.name)
        .toList(growable: false);

    final categoryNameSet = categoryNames.toSet();

    final includeLegacyCategory =
        retainLegacyCategory &&
        selectedCategory.trim().isNotEmpty &&
        !categoryNameSet.contains(selectedCategory);

    final dropdownNames = <String>{
      if (includeLegacyCategory) selectedCategory,
      ...categoryNames,
    }.toList(growable: false);

    final selectedValue = dropdownNames.contains(selectedCategory) ? selectedCategory : null;

    if (categoryValueNotifier.value != selectedValue) {
      categoryValueNotifier.value = selectedValue;
    }

    CategoryEntity? selectedCategoryEntity;

    for (final category in categories) {
      if (category.name == selectedCategory) {
        selectedCategoryEntity = category;
        break;
      }
    }

    final categoryId = selectedCategoryEntity?.id ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField2<String>(
          valueListenable: categoryValueNotifier,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: categoryHintText,
            prefixIcon: Icon(
              Icons.category_outlined,
              color: Theme.of(context).colorScheme.primary,
              size: 28,
            ),
          ),
          items: dropdownNames
              .map((name) => DropdownItem<String>(value: name, child: Text(name)))
              .toList(growable: false),
          onChanged: (value) {
            if (value != null && value != selectedCategory) {
              onCategoryChanged(value);
            }
          },
          validator: validateCategory
              ? (value) =>
                    value == null || value.trim().isEmpty ? 'Please select a category.' : null
              : null,
          dropdownStyleData: DropdownStyleData(
            width: MediaQuery.sizeOf(context).width - 34,
            offset: const Offset(-30, 0),
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Theme.of(context).colorScheme.surface,
            ),
          ),
          menuItemStyleData: const MenuItemStyleData(padding: EdgeInsets.symmetric(horizontal: 16)),
        ),
        const SizedBox(height: 20),
        Text(
          'Required skills',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          'Select one or more skills for this job.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        if (categoryId.isEmpty)
          Text(
            'Select a category to see available skills.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          )
        else
          _buildSkills(context, ref, categoryId),
      ],
    );
  }

  Widget _buildSkills(BuildContext context, WidgetRef ref, String categoryId) {
    final skillsAsync = ref.watch(skillsByCategoryProvider(categoryId));

    return skillsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Unable to load skills. Please try again.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
          TextButton(
            onPressed: () {
              ref.invalidate(skillsByCategoryProvider(categoryId));
            },
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (skills) {
        if (skills.isEmpty) {
          return Text(
            'No active skills are available for this category.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          );
        }

        final selectedIdSet = selectedSkillIds.toSet();
        if (selectedSkillIds.isEmpty && selectedSkillNames.isNotEmpty) {
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Previously saved skill: ${selectedSkillNames.join(', ')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          );
        }

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: skills
              .map((skill) {
                final selected = selectedIdSet.contains(skill.id);

                return FilterChip(
                  label: Text(skill.name),
                  selected: selected,
                  selectedColor: AppColors.employerPrimary.withValues(alpha: 0.14),
                  checkmarkColor: AppColors.employerPrimary,
                  side: BorderSide(
                    color: selected
                        ? AppColors.employerPrimary
                        : AppColors.textSecondary.withValues(alpha: 0.35),
                  ),
                  onSelected: (value) {
                    final nextSelected = skills
                        .where((item) => selectedIdSet.contains(item.id))
                        .toList();

                    if (value) {
                      if (!selectedIdSet.contains(skill.id)) {
                        nextSelected.add(skill);
                      }
                    } else {
                      nextSelected.removeWhere((item) => item.id == skill.id);
                    }

                    onSkillsChanged(nextSelected);
                  },
                );
              })
              .toList(growable: false),
        );
      },
    );
  }
}
