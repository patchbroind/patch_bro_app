import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';
import 'package:patch_bro/core/widgets/chat_button.dart';
import 'package:patch_bro/features/chat/presentation/providers/chat_providers.dart';
import 'package:patch_bro/features/job_sheets/presentation/pages/job_sheet_view_page.dart';
import 'package:patch_bro/features/job_sheets/presentation/pages/worker_create_job_sheet_page.dart';
import 'package:patch_bro/features/job_sheets/presentation/providers/job_sheet_providers.dart';
import 'package:patch_bro/features/worker/home/domain/entities/worker_home_job_entity.dart';
import 'package:patch_bro/features/worker/jobs/presentation/controllers/worker_job_progress_state.dart';
import 'package:patch_bro/features/worker/jobs/presentation/providers/worker_job_progress_providers.dart';
import 'package:patch_bro/features/worker/jobs/presentation/widgets/worker_job_description_card.dart';
import 'package:patch_bro/features/worker/jobs/presentation/widgets/worker_job_detail_section.dart';
import 'package:patch_bro/features/worker/jobs/presentation/widgets/worker_job_details_category_chip.dart';
import 'package:patch_bro/features/worker/jobs/presentation/widgets/worker_job_details_information_row.dart';
import 'package:patch_bro/features/worker/jobs/presentation/widgets/worker_job_images.dart';
import 'package:patch_bro/features/worker/jobs/presentation/widgets/worker_job_location_card.dart';
import 'package:patch_bro/features/worker/jobs/presentation/widgets/worker_job_schedule_card.dart';
import 'package:patch_bro/features/worker/jobs/presentation/widgets/worker_job_voice_player.dart';

class WorkerJobDetailsPage extends ConsumerStatefulWidget {
  const WorkerJobDetailsPage({super.key, required this.job});

  final WorkerHomeJobEntity job;

  @override
  ConsumerState<WorkerJobDetailsPage> createState() => _WorkerJobDetailsPageState();
}

class _WorkerJobDetailsPageState extends ConsumerState<WorkerJobDetailsPage> {
  bool _workStartedLocally = false;

  WorkerHomeJobEntity get job => widget.job;

  @override
  void initState() {
    super.initState();

    _workStartedLocally = job.status.trim().toLowerCase() == 'in_progress';
  }

  // ----------------------------------------------------------
  // JOB STATUS
  // ----------------------------------------------------------

  String get _statusLabel {
    final status = job.status.trim().toLowerCase();

    if (_workStartedLocally) {
      return 'In Progress';
    }

    switch (status) {
      case 'completed':
        return 'Completed';

      case 'cancelled':
      case 'canceled':
        return 'Cancelled';

      case 'expired':
        return 'Expired';

      case 'in_progress':
      case 'in-progress':
        return 'In Progress';

      case 'job_sheet_pending':
        return 'Job Sheet Pending';

      case 'job_sheet_confirmed':
        return 'Ready to Start';

      case 'accepted':
      case 'assigned':
        return 'Accepted';

      default:
        return 'Upcoming';
    }
  }

  Color get _statusColor {
    if (_workStartedLocally) {
      return WorkerColors.homePrimary;
    }

    switch (job.status.trim().toLowerCase()) {
      case 'completed':
        return WorkerColors.success;

      case 'cancelled':
      case 'canceled':
      case 'expired':
        return WorkerColors.error;

      default:
        return WorkerColors.homePrimary;
    }
  }

  // ----------------------------------------------------------
  // ACTIVE JOB
  // ----------------------------------------------------------

  bool get _isJobActive {
    final status = job.status.trim().toLowerCase();

    if (const {'completed', 'cancelled', 'canceled', 'expired'}.contains(status)) {
      return false;
    }

    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);

    final jobDate = DateTime(
      job.scheduledDate.year,
      job.scheduledDate.month,
      job.scheduledDate.day,
    );

    return !jobDate.isBefore(today);
  }

  // ----------------------------------------------------------
  // PROGRESS LABEL
  // ----------------------------------------------------------

  String _progressButtonLabel(String status) {
    switch (status) {
      case 'not_started':
        return 'On the way';

      case 'on_the_way':
        return 'Reached';

      case 'reached':
        return 'Create Work Confirmation';

      default:
        return 'On the way';
    }
  }

  IconData _progressButtonIcon(String status) {
    switch (status) {
      case 'not_started':
        return Icons.navigation_rounded;

      case 'on_the_way':
        return Icons.location_on_rounded;

      case 'reached':
        return Icons.description_outlined;

      default:
        return Icons.navigation_rounded;
    }
  }

  // ----------------------------------------------------------
  // BUILD
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = MediaQuery.sizeOf(context).width >= 700 ? 28.0 : 16.0;

    final progressProvider = workerJobProgressControllerProvider((
      job.id,
      job.workerProgressStatus,
    ));

    final progressState = ref.watch(progressProvider);

    final confirmationAsync = ref.watch(workConfirmationSheetProvider(job.id));

    final completionAsync = ref.watch(workCompletionSheetProvider(job.id));

    final chatConversationAsync = ref.watch(chatConversationByJobIdProvider(job.id));

    final hasActiveChat = chatConversationAsync.asData?.value?.isActive == true;

    final confirmationSheet = confirmationAsync.asData?.value;

    final completionSheet = completionAsync.asData?.value;

    final hasConfirmationSheet = confirmationSheet != null;

    final hasCompletionSheet = completionSheet != null;

    final isWorkStarted = _workStartedLocally || job.status.trim().toLowerCase() == 'in_progress';

    return Scaffold(
      backgroundColor: WorkerColors.homeBackground,

      appBar: AppBar(
        title: const Text('Job Details'),
        centerTitle: false,
        backgroundColor: WorkerColors.homeBackground,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 12, horizontalPadding, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),

                  const SizedBox(height: 16),

                  if (job.hasImages) ...[
                    WorkerJobImages(imageUrls: job.effectiveImageUrls),
                    const SizedBox(height: 16),
                  ],

                  WorkerJobScheduleCard(job: job),

                  const SizedBox(height: 16),

                  WorkerJobLocationCard(job: job),

                  const SizedBox(height: 16),

                  if (job.hasDescription) ...[
                    WorkerJobDescriptionCard(description: job.description),
                    const SizedBox(height: 16),
                  ],

                  if (job.hasVoiceNote) ...[
                    WorkerJobVoicePlayer(audioUrl: job.audioUrl!),
                    const SizedBox(height: 16),
                  ],

                  _buildInformation(context),

                  // ------------------------------------------------
                  // JOB CHAT
                  // ------------------------------------------------
                  if (_isJobActive && hasActiveChat) ...[
                    const SizedBox(height: 20),

                    ChatButton(jobId: job.id),
                  ],

                  // ------------------------------------------------
                  // JOB WORKFLOW ACTION
                  // ------------------------------------------------
                  if (_isJobActive) ...[
                    const SizedBox(height: 24),

                    if (!isWorkStarted)
                      _buildPreWorkActions(
                        context: context,
                        progressState: progressState,
                        confirmationSheet: confirmationSheet,
                        hasConfirmationSheet: hasConfirmationSheet,
                        isConfirmationLoading: confirmationAsync.isLoading,
                        progressProvider: progressProvider,
                      )
                    else
                      _buildWorkStartedActions(
                        context: context,
                        completionSheet: completionSheet,
                        hasCompletionSheet: hasCompletionSheet,
                        isCompletionLoading: completionAsync.isLoading,
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // BEFORE WORK STARTS
  // ----------------------------------------------------------

  Widget _buildPreWorkActions({
    required BuildContext context,
    required WorkerJobProgressState progressState,
    required dynamic confirmationSheet,
    required bool hasConfirmationSheet,
    required bool isConfirmationLoading,
    required dynamic progressProvider,
  }) {
    // Worker has not reached the location.
    if (progressState.status != 'reached') {
      return _buildProgressButton(
        context: context,
        progressState: progressState,
        onPressed: () async {
          final previousStatus = progressState.status;

          final success = await ref.read(progressProvider.notifier).advance();

          if (!context.mounted) return;

          if (success) {
            final message = previousStatus == 'not_started'
                ? 'You are on the way!'
                : 'You have reached the job location!';

            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(message), backgroundColor: WorkerColors.homePrimary),
              );
          } else {
            final errorMessage = ref.read(progressProvider).errorMessage;

            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(errorMessage ?? 'Unable to update job progress.'),
                  backgroundColor: WorkerColors.error,
                ),
              );
          }
        },
      );
    }

    // Worker has reached the location.
    if (!hasConfirmationSheet) {
      return _buildWorkflowButton(
        context: context,
        label: isConfirmationLoading ? 'Checking Work Sheet...' : 'Create Work Confirmation',
        icon: Icons.note_add_outlined,
        loading: isConfirmationLoading,
        onPressed: isConfirmationLoading
            ? null
            : () => _openCreateSheet(context, 'work_confirmation'),
        message: 'Create a work confirmation sheet and submit it to the employer for approval.',
      );
    }

    final confirmationStatus = confirmationSheet.confirmationStatus.toString().toLowerCase();

    // Employer has confirmed.
    if (confirmationStatus == 'confirmed') {
      return _buildWorkflowButton(
        context: context,
        label: 'Start Work',
        icon: Icons.play_circle_outline,
        loading: progressState.isLoading,
        onPressed: progressState.isLoading ? null : () => _startWork(context, progressProvider),
        message: 'Your work confirmation has been approved. You can now start the job.',
      );
    }

    // Employer requested changes.
    if (confirmationStatus == 'changes_requested') {
      return _buildWorkflowButton(
        context: context,
        label: 'Update Work Confirmation',
        icon: Icons.edit_note,
        loading: false,
        onPressed: () => _openCreateSheet(context, 'work_confirmation'),
        message: 'The employer has requested changes to your work confirmation sheet.',
      );
    }

    // Employer has not confirmed yet.
    return _buildWorkflowButton(
      context: context,
      label: 'Waiting for Employer',
      icon: Icons.hourglass_top_rounded,
      loading: false,
      onPressed: () => _openViewSheet(context, 'work_confirmation'),
      message:
          'Your work confirmation has been submitted. Tap to view it while waiting for the employer.',
    );
  }

  // ----------------------------------------------------------
  // START WORK
  // ----------------------------------------------------------

  Future<void> _startWork(BuildContext context, dynamic progressProvider) async {
    final success = await ref.read(progressProvider.notifier).startWork();

    if (!context.mounted) return;

    if (success) {
      setState(() {
        _workStartedLocally = true;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Work started successfully!')));

      // Refresh job sheet data.
      ref.invalidate(workConfirmationSheetProvider(job.id));
      ref.invalidate(workCompletionSheetProvider(job.id));

      return;
    }

    final errorMessage = ref.read(progressProvider).errorMessage;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(errorMessage ?? 'Unable to start work.'),
          backgroundColor: WorkerColors.error,
        ),
      );
  }

  // ----------------------------------------------------------
  // AFTER WORK STARTS
  // ----------------------------------------------------------

  Widget _buildWorkStartedActions({
    required BuildContext context,
    required dynamic completionSheet,
    required bool hasCompletionSheet,
    required bool isCompletionLoading,
  }) {
    if (!hasCompletionSheet) {
      return _buildWorkflowButton(
        context: context,
        label: isCompletionLoading
            ? 'Checking Completion Sheet...'
            : 'Create Work Completion Sheet',
        icon: Icons.assignment_turned_in_outlined,
        loading: isCompletionLoading,
        onPressed: isCompletionLoading ? null : () => _openCreateSheet(context, 'work_completion'),
        message:
            'After completing the job, submit your work completion sheet for employer approval.',
      );
    }

    final completionStatus = completionSheet.confirmationStatus.toString().toLowerCase();

    if (completionStatus == 'confirmed') {
      return _buildWorkflowButton(
        context: context,
        label: 'Completion Confirmed',
        icon: Icons.check_circle_outline,
        loading: false,
        onPressed: () => _openViewSheet(context, 'work_completion'),
        message: 'Your completion sheet has been confirmed by the employer.',
      );
    }

    if (completionStatus == 'changes_requested') {
      return _buildWorkflowButton(
        context: context,
        label: 'Update Completion Sheet',
        icon: Icons.edit_note,
        loading: false,
        onPressed: () => _openCreateSheet(context, 'work_completion'),
        message: 'The employer has requested changes to your completion sheet.',
      );
    }

    return _buildWorkflowButton(
      context: context,
      label: 'Waiting for Employer',
      icon: Icons.hourglass_top_rounded,
      loading: false,
      onPressed: () => _openViewSheet(context, 'work_completion'),
      message: 'Your completion sheet has been submitted and is waiting for employer confirmation.',
    );
  }

  // ----------------------------------------------------------
  // PROGRESS BUTTON
  // ----------------------------------------------------------

  Widget _buildProgressButton({
    required BuildContext context,
    required WorkerJobProgressState progressState,
    required VoidCallback onPressed,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPrimaryButton(
          label: _progressButtonLabel(progressState.status),
          backgroundColor: WorkerColors.homePrimary,
          labelStyle: const TextStyle(
            color: WorkerColors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
          leadingIcon: Icon(
            _progressButtonIcon(progressState.status),
            color: WorkerColors.white,
            size: 21,
          ),
          isLoading: progressState.isLoading,
          onPressed: progressState.isLoading ? null : onPressed,
        ),
      ],
    );
  }

  // ----------------------------------------------------------
  // WORKFLOW BUTTON
  // ----------------------------------------------------------

  Widget _buildWorkflowButton({
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool loading,
    required VoidCallback? onPressed,
    required String message,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPrimaryButton(
          label: label,
          backgroundColor: WorkerColors.homePrimary,
          labelStyle: const TextStyle(
            color: WorkerColors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
          leadingIcon: Icon(icon, color: WorkerColors.white, size: 21),
          isLoading: loading,
          onPressed: onPressed,
        ),

        const SizedBox(height: 10),

        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: WorkerColors.textSecondary, height: 1.5),
        ),
      ],
    );
  }

  // ----------------------------------------------------------
  // NAVIGATION
  // ----------------------------------------------------------

  Future<void> _openCreateSheet(BuildContext context, String sheetType) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkerCreateJobSheetPage(jobId: job.id, sheetType: sheetType),
      ),
    );

    if (!mounted) return;

    if (sheetType == 'work_confirmation') {
      ref.invalidate(workConfirmationSheetProvider(job.id));
    } else {
      ref.invalidate(workCompletionSheetProvider(job.id));
    }
  }

  Future<void> _openViewSheet(BuildContext context, String sheetType) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JobSheetViewPage(jobId: job.id, sheetType: sheetType),
      ),
    );

    if (!mounted) return;

    if (sheetType == 'work_confirmation') {
      ref.invalidate(workConfirmationSheetProvider(job.id));
    } else {
      ref.invalidate(workCompletionSheetProvider(job.id));
    }
  }

  // ----------------------------------------------------------
  // JOB HEADER
  // ----------------------------------------------------------

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: WorkerColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: WorkerColors.border),
        boxShadow: const [
          BoxShadow(color: WorkerColors.cardShadow, blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusLabel,
                  style: TextStyle(color: _statusColor, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),

              const Spacer(),

              Text(
                'Job #${job.id.length > 8 ? job.id.substring(0, 8) : job.id}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: WorkerColors.textSecondary),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            job.title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: WorkerColors.textPrimary,
            ),
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              WorkerJobDetailsCategoryChip(icon: Icons.category_outlined, label: job.category),

              WorkerJobDetailsCategoryChip(icon: Icons.handyman_outlined, label: job.title),
            ],
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // JOB INFORMATION
  // ----------------------------------------------------------

  Widget _buildInformation(BuildContext context) {
    return WorkerJobDetailSection(
      title: 'Job Information',
      icon: Icons.info_outline_rounded,
      child: Column(
        children: [
          WorkerJobDetailsInformationRow(label: 'Category', value: job.category),

          WorkerJobDetailsInformationRow(label: 'Skill', value: job.title),

          WorkerJobDetailsInformationRow(label: 'Status', value: _statusLabel),

          if (job.createdAt != null)
            WorkerJobDetailsInformationRow(
              label: 'Posted On',
              value: MaterialLocalizations.of(context).formatMediumDate(job.createdAt!),
            ),

          if (job.updatedAt != null)
            WorkerJobDetailsInformationRow(
              label: 'Last Updated',
              value: MaterialLocalizations.of(context).formatMediumDate(job.updatedAt!),
            ),
        ],
      ),
    );
  }
}

