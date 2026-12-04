
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/core/validators/validators.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';
import 'package:patch_bro/core/widgets/app_text_field.dart';
import 'package:patch_bro/features/worker/profile/presentation/widgets/worker_profile_section_widget.dart';

import '../providers/worker_profile_providers.dart';
import '../widgets/worker_profile_about.dart';
import '../widgets/worker_profile_header.dart';
import '../widgets/worker_profile_profession.dart';
import '../widgets/worker_profile_skills.dart';

class WorkerEditProfessionalInformationPage
    extends ConsumerStatefulWidget {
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

  static const _professions = [
    'Plumber',
    'Electrician',
    'Carpenter',
    'Painter',
    'AC Technician',
    'Mason',
    'Welder',
    'Tile Worker',
    'Gardener',
    'Cleaner',
    'Mechanic',
    'Other',
  ];

  static const _skills = [
    'Pipe Repair',
    'Bathroom',
    'Water Tank',
    'Wiring',
    'Fan Installation',
    'Switch Repair',
    'Furniture',
    'Wood Work',
    'Door Repair',
    'Interior Painting',
    'Exterior Painting',
    'Wall Finishing',
    'AC Repair',
    'AC Installation',
    'General Maintenance',
  ];

  String _profession = _professions.first;

  final Set<String> _selectedSkills = {};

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
    final profile = ref.read(workerProfileControllerProvider).profile;

    if (profile == null || _experienceController.text.isNotEmpty) {
      return;
    }

    _profession = _professions.contains(profile.profession)
        ? profile.profession
        : 'Other';

    _selectedSkills
      ..clear()
      ..addAll(profile.skills);

    _aboutController.text = profile.about;
    _experienceController.text = profile.experienceYears.toString();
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

    // Preserve the existing availability configuration.
    final existingProfile =
        ref.read(workerProfileControllerProvider).profile;

    final success = await ref
        .read(workerProfileControllerProvider.notifier)
        .saveProfile(
          profession: _profession,
          skills: _selectedSkills.toList(),
          about: _aboutController.text.trim(),
          experienceYears: experience,
          availabilityDays:
              existingProfile?.availabilityDays ?? const [],
          availableToday: existingProfile?.availableToday ?? false,
          availableTomorrow: existingProfile?.availableTomorrow ?? false,
          availabilitySchedule:
              existingProfile?.availabilitySchedule ?? const {},
        );

    if (!mounted) return;

    if (!success) {
      final error =
          ref.read(workerProfileControllerProvider).errorMessage;

      AppSnackbar.error(
        context,
        error ?? 'Unable to save professional information.',
      );
      return;
    }

    AppSnackbar.success(
      context,
      'Professional information updated.',
    );

    context.pop();
  }

  void _onProfessionChanged(String value) {
    setState(() {
      _profession = value;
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workerProfileControllerProvider);

    if (state.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: WorkerColors.primary,
          ),
        ),
      );
    }

    if (state.hasProfile) {
      _populateProfile();
    }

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

              WorkerProfileProfession(
                profession: _profession,
                professions: _professions,
                onChanged: _onProfessionChanged,
              ),
              const SizedBox(height: 24),

              WorkerProfileSkills(
                skills: _skills,
                selectedSkills: _selectedSkills,
                onSkillChanged: _onSkillChanged,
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

              WorkerProfileAbout(
                controller: _aboutController,
              ),
              const SizedBox(height: 32),

              AppPrimaryButton(
                label: 'Save Changes',
                isLoading: state.isSaving,
                backgroundColor: WorkerColors.primary,
                onPressed: state.isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
