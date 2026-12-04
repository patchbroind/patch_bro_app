
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:patch_bro/app/router/route_names.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';

import '../providers/worker_profile_providers.dart';

class WorkerProfessionalInformationPage
    extends ConsumerStatefulWidget {
  const WorkerProfessionalInformationPage({super.key});

  @override
  ConsumerState<WorkerProfessionalInformationPage> createState() =>
      _WorkerProfessionalInformationPageState();
}

class _WorkerProfessionalInformationPageState
    extends ConsumerState<WorkerProfessionalInformationPage> {

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref
          .read(workerProfileControllerProvider.notifier)
          .loadProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workerProfileControllerProvider);

    final profile = state.profile;

    return Scaffold(
      backgroundColor: WorkerColors.background,

      appBar: AppBar(
        title: const Text('Professional Information'),
        backgroundColor: WorkerColors.background,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
      ),

      body: state.isLoading && profile == null
          ? const Center(
              child: CircularProgressIndicator(
                color: WorkerColors.primary,
              ),
            )
          : profile == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_outlined,
                          size: 48,
                          color: WorkerColors.textMuted,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Unable to load professional information.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () {
                            ref
                                .read(workerProfileControllerProvider.notifier)
                                .loadProfile();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      32,
                    ),
                    children: [

                      // PROFESSION CARD

                      _InfoCard(
                        icon: Icons.handyman_outlined,
                        title: 'Profession',
                        child: Text(
                          profile.profession,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: WorkerColors.textPrimary,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // EXPERIENCE

                      _InfoCard(
                        icon: Icons.work_history_outlined,
                        title: 'Experience',
                        child: Text(
                          '${profile.experienceYears} Years',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: WorkerColors.textPrimary,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // SKILLS

                      _InfoCard(
                        icon: Icons.construction_outlined,
                        title: 'Skills & Services',
                        child: Wrap(
                          spacing: 9,
                          runSpacing: 9,
                          children: profile.skills.map((skill) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: WorkerColors.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: WorkerColors.primary.withValues(
                                    alpha: 0.2,
                                  ),
                                ),
                              ),
                              child: Text(
                                skill,
                                style: const TextStyle(
                                  color: WorkerColors.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ABOUT

                      _InfoCard(
                        icon: Icons.description_outlined,
                        title: 'About Me',
                        child: Text(
                          profile.about.trim().isEmpty
                              ? 'No description added yet.'
                              : profile.about,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: WorkerColors.textSecondary,
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      AppPrimaryButton(
                        label: 'Edit Professional Information',
                        leadingIcon: const Icon(
                          Icons.edit_outlined,
                          color: Colors.white,
                        ),
                        backgroundColor: WorkerColors.primary,
                        onPressed: () {
                          context.pushNamed(
                            RouteNames.workerEditProfessionalInformation,
                          );
                        },
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: WorkerColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: WorkerColors.border,
        ),
        boxShadow: const [
          BoxShadow(
            color: WorkerColors.cardShadow,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: WorkerColors.primary,
                size: 21,
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: WorkerColors.textPrimary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          child,
        ],
      ),
    );
  }
}
