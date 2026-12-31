import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/core/validators/validators.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';
import 'package:patch_bro/core/widgets/app_text_field.dart';
import 'package:patch_bro/features/worker/profile/presentation/widgets/worker_profile_section_widget.dart';
import 'package:patch_bro/shared/skills/presentation/providers/skillproviders.dart';
import 'package:patch_bro/shared/skills/presentation/widgets/multi_select_skill_chips.dart';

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
  final Set<String> _selectedSkills = {};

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

    _selectedSkills
      ..clear()
      ..addAll(profile.skills);

    _aboutController.text = profile.about;
    _experienceController.text = profile.experienceYears.toString();

    _profilePopulated = true;
  }

  void _onProfessionChanged(String value) {
    if (value == _profession) return;

    setState(() {
      _profession = value;

      // Skills belong to a category. Clear the previous category's
      // selections when the category changes.
      _selectedSkills.clear();
    });
  }

  void _onSkillChanged(String skill, bool selected) {
    setState(() {
      if (selected) {
        _selectedSkills.add(skill);
      } else {
        _selectedSkills.remove(skill);
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSkills.isEmpty) {
      AppSnackbar.error(context, 'Please select at least one skill.');
      return;
    }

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
          skills: _selectedSkills.toList(),
          about: _aboutController.text.trim(),
          experienceYears: experience,
          availabilityDays: existingProfile?.availabilityDays ?? const [],
          availableToday: existingProfile?.availableToday ?? false,
          availableTomorrow: existingProfile?.availableTomorrow ?? false,
          availabilitySchedule:
              existingProfile?.availabilitySchedule ?? const {},
        );

    if (!mounted) return;

    if (!success) {
      final error = ref.read(workerProfileControllerProvider).errorMessage;

      AppSnackbar.error(
        context,
        error ?? 'Unable to save professional information.',
      );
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
        body: Center(
          child: CircularProgressIndicator(color: WorkerColors.primary),
        ),
      );
    }

    if (profileState.hasProfile) {
      _populateProfile();
    }

    final categories = categoriesAsync.value ?? [];

    final categoryNames = categories
        .where((category) => category.isActive)
        .map((category) => category.name)
        .toList();

    // Preserve an existing profession if it is no longer in the
    // active catalogue. The user can select a current category.
    if (_profession.isNotEmpty && !categoryNames.contains(_profession)) {
      categoryNames.insert(0, _profession);
    }

    final selectedCategory = categories
        .where((category) => category.name == _profession)
        .firstOrNull;

    final skillsAsync = selectedCategory == null
        ? null
        : ref.watch(skillsByCategoryProvider(selectedCategory.id));

    final availableSkills = skillsAsync?.value ?? [];

    final selectedSkillIds = availableSkills
        .where((skill) => _selectedSkills.contains(skill.name))
        .map((skill) => skill.id)
        .toSet();

    final legacySelectedSkills = _selectedSkills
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
                    child: CircularProgressIndicator(
                      color: WorkerColors.primary,
                    ),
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
                        onPressed: () => ref.invalidate(categoriesProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (categoryNames.isNotEmpty)
                WorkerProfileProfession(
                  profession: _profession,
                  professions: categoryNames,
                  onChanged: _onProfessionChanged,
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
                          child: CircularProgressIndicator(
                            color: WorkerColors.primary,
                          ),
                        ),
                      )
                    : skillsAsync.hasError
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Unable to load skills.'),
                          TextButton(
                            onPressed: () => ref.invalidate(
                              skillsByCategoryProvider(selectedCategory.id),
                            ),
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
                                skill.name,
                                !_selectedSkills.contains(skill.name),
                              );
                            },
                          ),

                          if (legacySelectedSkills.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Previously saved skills not in the current catalogue:',
                              style: TextStyle(
                                color: WorkerColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: legacySelectedSkills.map((name) {
                                return FilterChip(
                                  label: Text(name),
                                  selected: true,
                                  onSelected: (_) {
                                    _onSkillChanged(name, false);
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
                onPressed: profileState.isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
