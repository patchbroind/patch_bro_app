
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:patch_bro/app/router/route_names.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';
import 'package:patch_bro/features/auth/presentation/providers/auth_providers.dart';

import '../providers/worker_personal_information_providers.dart';

class WorkerPersonalInformationPage extends ConsumerStatefulWidget {
  const WorkerPersonalInformationPage({super.key});

  @override
  ConsumerState<WorkerPersonalInformationPage> createState() =>
      _WorkerPersonalInformationPageState();
}

class _WorkerPersonalInformationPageState
    extends ConsumerState<WorkerPersonalInformationPage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(workerPersonalInformationControllerProvider.notifier)
            .loadProfile();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workerPersonalInformationControllerProvider);
    final profile = state.profile;
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: WorkerColors.background,
      appBar: AppBar(
        title: const Text('Personal Information'),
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
                          Icons.person_off_outlined,
                          size: 48,
                          color: WorkerColors.textMuted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          state.errorMessage ??
                              'Unable to load personal information.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: () {
                            ref
                                .read(
                                  workerPersonalInformationControllerProvider
                                      .notifier,
                                )
                                .loadProfile();
                          },
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: WorkerColors.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.account_circle_outlined,
                              size: 34,
                              color: WorkerColors.primary,
                            ),
                            SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Personal details',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: WorkerColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Keep your contact and address information up to date.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: WorkerColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      _DetailCard(
                        title: 'Basic Information',
                        icon: Icons.person_outline,
                        children: [
                          _DetailRow(
                            label: 'Full Name',
                            value: profile.name,
                          ),
                          _DetailRow(
                            label: 'Phone Number',
                            value: profile.phone,
                          ),
                          _DetailRow(
                            label: 'Email Address',
                            value: user?.email ?? 'Not available',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      _DetailCard(
                        title: 'Address',
                        icon: Icons.location_on_outlined,
                        children: [
                          _DetailRow(
                            label: 'Address Line 1',
                            value: profile.address1,
                          ),
                          _DetailRow(
                            label: 'Address Line 2',
                            value: profile.address2,
                          ),
                          _DetailRow(
                            label: 'PIN Code',
                            value: profile.pinCode,
                          ),
                          _DetailRow(
                            label: 'State',
                            value: profile.state,
                          ),
                          _DetailRow(
                            label: 'Location',
                            value: profile.locationAddress,
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      AppPrimaryButton(
                        label: 'Edit Personal Information',
                        backgroundColor: WorkerColors.primary,
                        leadingIcon: const Icon(
                          Icons.edit_outlined,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          context.pushNamed(
                            RouteNames.workerEditPersonalInformation,
                          );
                        },
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: WorkerColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: WorkerColors.border),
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
              Icon(icon, color: WorkerColors.primary),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: WorkerColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: WorkerColors.textSecondary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: WorkerColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
