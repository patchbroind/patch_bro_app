import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/app/router/route_names.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/widgets/profile_avatar_widget.dart';
import 'package:patch_bro/features/auth/presentation/providers/auth_providers.dart';

import '../providers/worker_aadhaar_providers.dart';
import '../providers/worker_profile_providers.dart';
import '../widgets/worker_profile_menu_card.dart';

class WorkerProfilePage extends ConsumerStatefulWidget {
  const WorkerProfilePage({super.key, this.isSetup = false});

  final bool isSetup;

  @override
  ConsumerState<WorkerProfilePage> createState() => _WorkerProfilePageState();
}

class _WorkerProfilePageState extends ConsumerState<WorkerProfilePage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.read(workerProfileControllerProvider.notifier).loadProfile();

      ref.read(workerAadhaarControllerProvider.notifier).loadStatus();
    });
  }

  String _verificationLabel(String status) {
    switch (status) {
      case 'verified':
        return 'Verified';
      case 'pending':
        return 'Under Review';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Not Verified';
    }
  }

  Color _verificationColor(String status) {
    switch (status) {
      case 'verified':
        return WorkerColors.success;
      case 'pending':
        return WorkerColors.warning;
      case 'rejected':
        return WorkerColors.error;
      default:
        return WorkerColors.textSecondary;
    }
  }

  double _profileCompletion(dynamic profile) {
    if (profile == null) return 0;

    int completed = 0;

    if (profile.profession.isNotEmpty) completed++;
    if (profile.skills.isNotEmpty) completed++;
    if (profile.about.isNotEmpty) completed++;
    if (profile.experienceYears > 0) completed++;

    return completed / 4;
  }

  @override
  Widget build(BuildContext context) {
    final workerState = ref.watch(workerProfileControllerProvider);

    final aadhaarState = ref.watch(workerAadhaarControllerProvider);

    final user = ref.watch(currentUserProvider);

    final profile = workerState.profile;

    final completion = _profileCompletion(profile);

    final verificationStatus = aadhaarState.verification.status;

    final displayName = user?.email?.split('@').first ?? user?.phone ?? 'Worker';

    return Scaffold(
      backgroundColor: WorkerColors.background,

      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.w800, color: WorkerColors.textPrimary),
        ),
        backgroundColor: WorkerColors.background,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () {
              context.pushNamed(RouteNames.workerSettings);
            },
            icon: const Icon(Icons.settings_outlined, color: WorkerColors.textPrimary),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: SafeArea(
        child: workerState.isLoading && profile == null
            ? const Center(child: CircularProgressIndicator(color: WorkerColors.primary))
            : RefreshIndicator(
                color: WorkerColors.primary,
                onRefresh: () async {
                  await ref.read(workerProfileControllerProvider.notifier).loadProfile();

                  await ref.read(workerAadhaarControllerProvider.notifier).loadStatus();
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    // ==========================================
                    // PROFILE HEADER
                    // ==========================================

                    _ProfileHeaderCard(
                      name: displayName,
                      profession: profile?.profession ?? 'Worker',
                      email: user?.email,
                      completion: completion,
                    ),

                    const SizedBox(height: 28),

                    // ==========================================
                    // ACCOUNT
                    // ==========================================
                    const _SectionHeading(title: 'My Account'),

                    const SizedBox(height: 12),

                    WorkerProfileMenuCard(
                      icon: Icons.person_outline_rounded,
                      title: 'Personal Information',
                      subtitle: 'Manage your personal details',
                      onTap: () {
                        context.pushNamed(RouteNames.workerPersonalInformation);
                      },
                    ),

                    const SizedBox(height: 12),

                    WorkerProfileMenuCard(
                      icon: Icons.work_outline_rounded,
                      title: 'Professional Information',
                      subtitle: 'Profession, skills and experience',
                      onTap: () {
                        context.pushNamed(RouteNames.workerProfessionalInformation);
                      },
                    ),

                    const SizedBox(height: 12),

                    WorkerProfileMenuCard(
                      icon: Icons.verified_user_outlined,
                      title: 'ID Verification',
                      subtitle: 'Aadhaar identity verification',
                      trailing: _VerificationBadge(
                        label: _verificationLabel(verificationStatus),
                        color: _verificationColor(verificationStatus),
                      ),
                      onTap: () {
                        context.pushNamed(RouteNames.workerIdVerification);
                      },
                    ),

                    const SizedBox(height: 28),

                    // ==========================================
                    // PREFERENCES
                    // ==========================================
                    const _SectionHeading(title: 'Preferences & Support'),

                    const SizedBox(height: 12),

                    WorkerProfileMenuCard(
                      icon: Icons.settings_outlined,
                      title: 'Settings',
                      subtitle: 'Password and account preferences',
                      onTap: () {
                        context.pushNamed(RouteNames.workerSettings);
                      },
                    ),

                    const SizedBox(height: 12),

                    WorkerProfileMenuCard(
                      icon: Icons.headset_mic_outlined,
                      title: 'Help & Support',
                      subtitle: 'Get help with PatchBro',
                      onTap: () {
                        context.pushNamed(RouteNames.workerHelpSupport);
                      },
                    ),

                    const SizedBox(height: 24),

                    Center(
                      child: Text(
                        'PatchBro Worker',
                        style: TextStyle(
                          color: WorkerColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

// ============================================================
// PROFILE HEADER
// ============================================================

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.name,
    required this.profession,
    required this.email,
    required this.completion,
  });

  final String name;
  final String profession;
  final String? email;
  final double completion;

  @override
  Widget build(BuildContext context) {
    final percentage = (completion * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFEDD5), Color(0xFFFFF7ED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: WorkerColors.primary.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ProfileAvatarWidget(
                size: 66,
                name: name,
                imageUrl: null,
                fallbackColor: WorkerColors.primary,
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: WorkerColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      profession,
                      style: const TextStyle(
                        fontSize: 13,
                        color: WorkerColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    if (email != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        email!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: WorkerColors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),

              const Icon(Icons.person_pin_circle_outlined, color: WorkerColors.primary, size: 26),
            ],
          ),

          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Profile completion',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: WorkerColors.textPrimary,
                ),
              ),

              Text(
                '$percentage%',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: WorkerColors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 9),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: completion,
              minHeight: 7,
              backgroundColor: Colors.white,
              color: WorkerColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SECTION HEADING
// ============================================================

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: WorkerColors.textPrimary,
      ),
    );
  }
}

// ============================================================
// VERIFICATION BADGE
// ============================================================

class _VerificationBadge extends StatelessWidget {
  const _VerificationBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800),
      ),
    );
  }
}
