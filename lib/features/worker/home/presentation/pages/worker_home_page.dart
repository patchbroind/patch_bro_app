
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/app/router/route_names.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/features/notifications/presentation/providers/notifications_providers.dart';
import 'package:patch_bro/features/profile/presentation/providers/profile_providers.dart';
import 'package:patch_bro/features/worker/home/domain/entities/worker_home_job_entity.dart';
import 'package:patch_bro/features/worker/home/presentation/widgets/promotional_ad_banner.dart';
import 'package:patch_bro/features/worker/home/presentation/widgets/worker_elite_progress_banner.dart';
import 'package:patch_bro/features/worker/home/presentation/widgets/worker_home_header_section.dart';
import 'package:patch_bro/features/worker/home/presentation/widgets/worker_latest_invitation_section.dart';
import 'package:patch_bro/features/worker/home/presentation/widgets/worker_upcoming_work_section.dart';
import 'package:patch_bro/features/worker/invitations/presentation/providers/worker_invitations_providers.dart';
import 'package:patch_bro/features/worker/profile/presentation/providers/worker_profile_providers.dart';
import 'package:patch_bro/features/shared/invitations/domain/entities/job_invitation_entity.dart';

import '../providers/worker_elite_progress_providers.dart';
import '../providers/worker_home_providers.dart';

class WorkerHomePage extends ConsumerStatefulWidget {
  const WorkerHomePage({super.key});

  @override
  ConsumerState<WorkerHomePage> createState() => _WorkerHomePageState();
}

class _WorkerHomePageState extends ConsumerState<WorkerHomePage> {
  String _displayName = 'Worker';
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.read(workerHomeControllerProvider.notifier).load();
      ref.read(workerProfileControllerProvider.notifier).loadProfile();
      ref.read(workerInvitationsControllerProvider.notifier).initialize();

      // Initialize the shared notification inbox.
      ref.read(notificationInboxControllerProvider.notifier).initialize();

      _loadBasicProfile();
    });
  }

  Future<void> _loadBasicProfile() async {
    try {
      final profile = await ref.read(profileRepositoryProvider).getCurrentProfile();

      if (!mounted) return;

      setState(() {
        _displayName = (profile?['name'] as String?)?.trim().isNotEmpty == true
            ? profile!['name'].toString()
            : 'Worker';

        _avatarUrl = profile?['avatar_url']?.toString();
      });
    } catch (_) {
      // Silently fall back to generic worker identity.
    }
  }

  Future<void> _refresh() async {
    await ref.read(workerHomeControllerProvider.notifier).load();

    await ref.read(workerProfileControllerProvider.notifier).loadProfile();

    await ref.read(workerInvitationsControllerProvider.notifier).load();

    // Refresh notifications through the shared inbox controller.
    await ref.read(notificationInboxControllerProvider.notifier).load();

    await _loadBasicProfile();

    // Refresh authoritative Elite progress independently
    // from the assigned jobs list.
    ref.invalidate(workerEliteProgressProvider);

    try {
      await ref.read(workerEliteProgressProvider.future);
    } catch (_) {
      // The banner displays its own error and retry state.
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(workerHomeControllerProvider);

    final invitationState = ref.watch(workerInvitationsControllerProvider);

    final profileState = ref.watch(workerProfileControllerProvider);

    // Read unread count from the shared notification inbox.
    final notificationState = ref.watch(notificationInboxControllerProvider);

    final eliteProgressAsync = ref.watch(workerEliteProgressProvider);

    final latestInvitation = _latestInvitation(invitationState.invitations);

    final upcomingJobs = _upcomingJobs(homeState.jobs);

    return Scaffold(
      backgroundColor: WorkerColors.homeBackground,
      body: RefreshIndicator(
        color: WorkerColors.homePrimary,
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            WorkerHomeHeaderSection(
              name: _displayName,
              avatarUrl: _avatarUrl ?? profileState.profile?.avatarUrl,
              unreadCount: notificationState.unreadCount,
            ),

            const SizedBox(height: 16),

            WorkerLatestInvitationSection(
              invitation: latestInvitation,
              isLoading: invitationState.isLoading,
              errorMessage: invitationState.errorMessage,
              onRetry: () => ref.read(workerInvitationsControllerProvider.notifier).retry(),
              respondingInvitationId: invitationState.respondingInvitationId,
              respondingAction: invitationState.respondingAction,
              onAccept: (id) async {
                await ref.read(workerInvitationsControllerProvider.notifier).accept(id);
              },
              onDecline: (id) async {
                await ref.read(workerInvitationsControllerProvider.notifier).reject(id);
              },
              onOpenDetails: (invitation) {
                context.pushNamed(RouteNames.workerInvitationDetails, extra: invitation);
              },
            ),

            const SizedBox(height: 16),

            WorkerUpcomingWorksSection(
              jobs: upcomingJobs,
              isLoading: homeState.isLoading,
              errorMessage: homeState.errorMessage,
              onViewAll: () => context.pushNamed(RouteNames.workerJobs),
              onJobTap: (job) {
                context.pushNamed(
                  RouteNames.workerJobDetails,
                  pathParameters: {'jobId': job.id},
                  extra: job,
                );
              },
            ),

            const SizedBox(height: 16),

            // Elite progress comes directly from the backend.
            eliteProgressAsync.when(
              data: (eliteProgress) {
                if (!eliteProgress.isEnabled) {
                  return const SizedBox.shrink();
                }

                return WorkerEliteProgressBanner(
                  completedCount: eliteProgress.completedJobs,
                  target: eliteProgress.targetJobs,
                  progress: eliteProgress.progress,
                  isElite: eliteProgress.isElite,
                );
              },
              loading: () {
                return const WorkerEliteProgressBanner(
                  completedCount: 0,
                  target: 0,
                  progress: 0,
                  isLoading: true,
                );
              },
              error: (error, stackTrace) {
                return WorkerEliteProgressBanner(
                  completedCount: 0,
                  target: 0,
                  progress: 0,
                  errorMessage: 'Unable to load Elite progress. Please try again.',
                  onRetry: () {
                    ref.invalidate(workerEliteProgressProvider);
                  },
                );
              },
            ),

            const SizedBox(height: 16),

            const PromotionalAdBanner(),
          ],
        ),
      ),
    );
  }

  JobInvitationEntity? _latestInvitation(List<JobInvitationEntity> invitations) {
    final eligible = invitations
        .where((item) => item.isPending && item.expiresAt.isAfter(DateTime.now()))
        .toList(growable: false);

    if (eligible.isEmpty) return null;

    eligible.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return eligible.first;
  }

  List<WorkerHomeJobEntity> _upcomingJobs(List<WorkerHomeJobEntity> jobs) {
    final today = DateTime.now();

    final startOfToday = DateTime(today.year, today.month, today.day);

    return jobs.where((job) {
      final status = job.status.toLowerCase();

      final jobDate = DateTime(
        job.scheduledDate.year,
        job.scheduledDate.month,
        job.scheduledDate.day,
      );

      return !{'completed', 'cancelled', 'canceled', 'expired'}.contains(status) &&
          !jobDate.isBefore(startOfToday);
    }).toList()..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
  }
}
