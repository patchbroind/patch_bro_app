import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/core/validators/validators.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';
import 'package:patch_bro/core/widgets/app_text_field.dart';
import 'package:patch_bro/features/worker/profile/presentation/widgets/worker_profile_section_widget.dart';
import 'package:patch_bro/features/shared/skills/presentation/providers/skillproviders.dart';
import 'package:patch_bro/features/shared/skills/presentation/widgets/multi_select_skill_chips.dart';

import '../providers/worker_profile_providers.dart';
import '../widgets/worker_profile_about.dart';
import '../widgets/worker_profile_header.dart';
import '../widgets/worker_profile_profession.dart';

class WorkerEditProfessionalInformationPage extends ConsumerStatefulWidget {
  const WorkerEditProfessionalInformationPage({super.key});

  @override
  ConsumerState<WorkerEditProfessionalInformationPage> createState() =>
      _WorkerEditProfessionalInformationPageState();
}

class _WorkerEditProfessionalInformationPageState
    extends ConsumerState<WorkerEditProfessionalInformationPage> {
  final _formKey = GlobalKey<FormState>();
  final _aboutController = TextEditingController();
  final _experienceController = TextEditingController();

  String _profession = '';
  String? _categoryId;

  // UUIDs are now the primary selection state.
  final Set<String> _selectedSkillIds = {};

  // Old skill names that cannot be mapped to the active catalogue.
  final Set<String> _legacySelectedSkills = {};

  bool _profilePopulated = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.read(workerProfileControllerProvider.notifier).loadProfile();
    });
  }

  @override
  void dispose() {
    _aboutController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  void _populateProfile() {
    if (_profilePopulated) return;

    final profile = ref.read(workerProfileControllerProvider).profile;
    if (profile == null) return;

    _profession = profile.profession;
    _categoryId = profile.categoryId;

    _selectedSkillIds
      ..clear()
      ..addAll(profile.skillIds);

    // Keep legacy names temporarily. Once the catalogue loads, names
    // that match active skills are converted to their UUID selections.
    _legacySelectedSkills
      ..clear()
      ..addAll(profile.skills);

    _aboutController.text = profile.about;
    _experienceController.text = profile.experienceYears.toString();

    _profilePopulated = true;
  }

  void _onProfessionChanged(String value, String? categoryId) {
    if (value == _profession && categoryId == _categoryId) return;

    setState(() {
      _profession = value;
      _categoryId = categoryId;

      // Skills belong to a category. Clear previous selections.
      _selectedSkillIds.clear();
      _legacySelectedSkills.clear();
    });
  }

  void _onSkillChanged(String skillId, bool currentlySelected, String skillName) {
    setState(() {
      if (currentlySelected) {
        _selectedSkillIds.remove(skillId);
      } else {
        _selectedSkillIds.add(skillId);
      }

      _legacySelectedSkills.remove(skillName);
    });
  }

  Future<void> _save({required List<dynamic> availableSkills, required String? categoryId}) async {
    if (!_formKey.currentState!.validate()) return;

    if (categoryId == null || categoryId.isEmpty) {
      AppSnackbar.error(context, 'Please select a profession.');
      return;
    }

    // Find legacy skill names that no longer exist in the catalogue.
    final availableSkillNames = availableSkills.map((skill) => skill.name as String).toSet();

    final unmatchedLegacySkills = _legacySelectedSkills
        .where((name) => !availableSkillNames.contains(name))
        .toList();

    if (unmatchedLegacySkills.isNotEmpty) {
      AppSnackbar.error(
        context,
        'Some previously saved skills are no longer available. '
        'Please remove those skills before saving.',
      );
      return;
    }

    // Include both newly selected UUIDs and valid legacy skill names.
    final selectedSkills = availableSkills.where((skill) {
      return _selectedSkillIds.contains(skill.id) || _legacySelectedSkills.contains(skill.name);
    }).toList();

    if (selectedSkills.isEmpty) {
      AppSnackbar.error(context, 'Please select at least one skill.');
      return;
    }

    final selectedSkillIds = selectedSkills.map((skill) => skill.id as String).toList();

    final selectedSkillNames = selectedSkills.map((skill) => skill.name as String).toList();

    final experience = int.tryParse(_experienceController.text.trim());

    if (experience == null || experience < 0) {
      AppSnackbar.error(context, 'Please enter valid experience.');
      return;
    }

    final existingProfile = ref.read(workerProfileControllerProvider).profile;

    final success = await ref
        .read(workerProfileControllerProvider.notifier)
        .saveProfile(
          profession: _profession,
          skills: selectedSkillNames,
          categoryId: categoryId,
          skillIds: selectedSkillIds,
          about: _aboutController.text.trim(),
          experienceYears: experience,
          availabilityDays: existingProfile?.availabilityDays ?? const [],
          availableToday: existingProfile?.availableToday ?? false,
          availableTomorrow: existingProfile?.availableTomorrow ?? false,
          availabilitySchedule: existingProfile?.availabilitySchedule ?? const {},
        );

    if (!mounted) return;

    if (!success) {
      final error = ref.read(workerProfileControllerProvider).errorMessage;

      AppSnackbar.error(context, error ?? 'Unable to save professional information.');
      return;
    }

    AppSnackbar.success(context, 'Professional information updated.');

    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(workerProfileControllerProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    if (profileState.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: WorkerColors.primary)),
      );
    }

    if (profileState.hasProfile) {
      _populateProfile();
    }

    final categories = categoriesAsync.value ?? [];

    final activeCategories = categories.where((category) => category.isActive).toList();

    final categoryNames = activeCategories.map((category) => category.name).toList();

    // Preserve an old profession in the dropdown if it is no longer
    // available in the active catalogue.
    if (_profession.isNotEmpty && !categoryNames.contains(_profession)) {
      categoryNames.insert(0, _profession);
    }

    // Prefer category UUID. Fall back to the legacy profession name
    // for profiles that have not yet been mapped.
    final selectedCategory = activeCategories.where((category) {
      if (_categoryId != null && _categoryId!.isNotEmpty) {
        return category.id == _categoryId;
      }

      return category.name == _profession;
    }).firstOrNull;

    final effectiveCategoryId = selectedCategory?.id;

    final skillsAsync = selectedCategory == null
        ? null
        : ref.watch(skillsByCategoryProvider(selectedCategory.id));

    final availableSkills = skillsAsync?.value ?? [];

    // Restore legacy name selections using exact catalogue matches.
    // This is only a migration fallback; all current selections are
    // maintained by UUID from this point onward.
    final matchedLegacySkills = availableSkills
        .where((skill) => _legacySelectedSkills.contains(skill.name))
        .toList();

    final selectedSkillIds = <String>{
      ..._selectedSkillIds,
      ...matchedLegacySkills.map((skill) => skill.id),
    };

    final unmatchedLegacySkills = _legacySelectedSkills
        .where((name) => !availableSkills.any((skill) => skill.name == name))
        .toList();

    return Scaffold(
      backgroundColor: WorkerColors.background,
      appBar: AppBar(
        title: const Text('Edit Professional Information'),
        backgroundColor: WorkerColors.background,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              WorkerProfileHeader(isSetup: false),

              const SizedBox(height: 24),

              if (categoriesAsync.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(color: WorkerColors.primary),
                  ),
                )
              else if (categoriesAsync.hasError)
                WorkerProfileSection(
                  title: 'Profession',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Unable to load categories.'),
                      TextButton(
                        onPressed: () {
                          ref.invalidate(categoriesProvider);
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (categoryNames.isNotEmpty)
                WorkerProfileProfession(
                  profession: _profession,
                  professions: categoryNames,
                  onChanged: (value) {
                    final category = activeCategories
                        .where((item) => item.name == value)
                        .firstOrNull;

                    _onProfessionChanged(value, category?.id);
                  },
                )
              else
                const WorkerProfileSection(
                  title: 'Profession',
                  child: Text('No active categories available.'),
                ),

              const SizedBox(height: 24),

              WorkerProfileSection(
                title: 'Skills',
                subtitle: 'Select all the services you can provide.',
                child: selectedCategory == null
                    ? const Text('Select a category to view its skills.')
                    : skillsAsync!.isLoading
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(color: WorkerColors.primary),
                        ),
                      )
                    : skillsAsync.hasError
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Unable to load skills.'),
                          TextButton(
                            onPressed: () {
                              ref.invalidate(skillsByCategoryProvider(selectedCategory.id));
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MultiSelectSkillChips(
                            skills: availableSkills,
                            selectedSkillIds: selectedSkillIds,
                            onSkillChanged: (skill) {
                              _onSkillChanged(
                                skill.id,
                                selectedSkillIds.contains(skill.id),
                                skill.name,
                              );
                            },
                          ),

                          if (unmatchedLegacySkills.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Previously saved skills not in the current catalogue. '
                              'Remove these before saving your updated skills:',
                              style: TextStyle(color: WorkerColors.textSecondary, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: unmatchedLegacySkills.map((name) {
                                return FilterChip(
                                  label: Text(name),
                                  selected: true,
                                  onSelected: (_) {
                                    setState(() {
                                      _legacySelectedSkills.remove(name);
                                    });
                                  },
                                  selectedColor: WorkerColors.primaryLight,
                                  checkmarkColor: WorkerColors.primary,
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
              ),

              const SizedBox(height: 24),

              WorkerProfileSection(
                title: 'Experience (Years)',
                child: AppTextField(
                  controller: _experienceController,
                  hintText: 'Years of experience',
                  icon: Icons.work_history_outlined,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: Validators.required,
                ),
              ),

              const SizedBox(height: 24),

              WorkerProfileAbout(controller: _aboutController),

              const SizedBox(height: 32),

              AppPrimaryButton(
                label: 'Save Changes',
                isLoading: profileState.isSaving,
                backgroundColor: WorkerColors.primary,
                onPressed:
                    profileState.isSaving ||
                        skillsAsync == null ||
                        skillsAsync.isLoading ||
                        skillsAsync.hasError
                    ? null
                    : () {
                        _save(availableSkills: availableSkills, categoryId: effectiveCategoryId);
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
