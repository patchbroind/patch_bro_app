import 'package:material_ui/material_ui.dart';

import '../../domain/entities/skill_entity.dart';

class MultiSelectSkillChips extends StatelessWidget {
  const MultiSelectSkillChips({
    super.key,
    required this.skills,
    required this.selectedSkillIds,
    required this.onSkillChanged,
    this.emptyMessage = 'No skills available for this category.',
  });

  final List<SkillEntity> skills;
  final Set<String> selectedSkillIds;
  final ValueChanged<SkillEntity> onSkillChanged;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (skills.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          emptyMessage,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: skills.map((skill) {
        final isSelected = selectedSkillIds.contains(skill.id);

        return FilterChip(
          label: Text(skill.name),
          selected: isSelected,
          onSelected: (_) => onSkillChanged(skill),
          selectedColor:
              Theme.of(context).colorScheme.primaryContainer,
          checkmarkColor:
              Theme.of(context).colorScheme.primary,
        );
      }).toList(),
    );
  }
}