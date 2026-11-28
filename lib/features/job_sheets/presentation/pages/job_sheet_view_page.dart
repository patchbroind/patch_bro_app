
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/entities/job_sheet_entity.dart';
import '../providers/job_sheet_providers.dart';

class JobSheetViewPage extends ConsumerWidget {
  const JobSheetViewPage({
    super.key,
    required this.jobId,
    this.sheetType = 'work_confirmation',
  });

  final String jobId;
  final String sheetType;

  bool get isCompletion => sheetType == 'work_completion';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sheetAsync = ref.watch(
      isCompletion
          ? workCompletionSheetProvider(jobId)
          : workConfirmationSheetProvider(jobId),
    );

    return Scaffold(
      backgroundColor: WorkerColors.homeBackground,
      appBar: AppBar(
        title: Text(isCompletion ? 'Work Completion Sheet' : 'Work Confirmation Sheet'),
        backgroundColor: WorkerColors.homeBackground,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
      ),
      body: sheetAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Unable to load Job Sheet.\n$error'),
          ),
        ),
        data: (sheet) {
          if (sheet == null) {
            return Center(
              child: Text(
                isCompletion
                    ? 'Work Completion Sheet has not been submitted yet.'
                    : 'Work Confirmation Sheet has not been submitted yet.',
                textAlign: TextAlign.center,
              ),
            );
          }

          return _JobSheetContent(sheet: sheet);
        },
      ),
    );
  }
}

class _JobSheetContent extends StatelessWidget {
  const _JobSheetContent({required this.sheet});

  final JobSheetEntity sheet;

  @override
  Widget build(BuildContext context) {
    final originalJob = sheet.originalJob;

    final isCompletion = sheet.sheetType == 'work_completion';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatusCard(context, isCompletion),

              const SizedBox(height: 16),

              _section(
                title: isCompletion ? 'Completed Work Summary' : 'Work Confirmation Summary',
                child: Text(
                  sheet.workSummary,
                  style: const TextStyle(fontSize: 15, height: 1.6),
                ),
              ),

              if (_hasText(sheet.materialsUsed)) ...[
                const SizedBox(height: 16),
                _section(
                  title: 'Materials Used',
                  child: Text(sheet.materialsUsed!),
                ),
              ],

              if (_hasText(sheet.additionalNotes)) ...[
                const SizedBox(height: 16),
                _section(
                  title: 'Additional Notes',
                  child: Text(sheet.additionalNotes!),
                ),
              ],

              if (sheet.workerImages.isNotEmpty) ...[
                const SizedBox(height: 16),
                _section(
                  title: isCompletion ? 'Completion Photos' : 'Work Photos',
                  child: _imageGallery(sheet.workerImages),
                ),
              ],

              if (sheet.workerAudio != null) ...[
                const SizedBox(height: 16),
                _section(
                  title: 'Voice Recording',
                  child: OutlinedButton.icon(
                    onPressed: () => _openUrl(sheet.workerAudio!.url),
                    icon: const Icon(Icons.play_circle_outline),
                    label: const Text('Open Voice Recording'),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              _section(
                title: 'Original Job Details',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _detail('Category', originalJob['category']),
                    _detail('Skill', originalJob['skill']),
                    _detail('Date', originalJob['scheduled_date']),
                    _detail('Time', originalJob['scheduled_time']),
                    _detail('Location', originalJob['location_address']),
                    if (_hasText(originalJob['description']))
                      _detail('Description', originalJob['description']),
                  ],
                ),
              ),

              if (sheet.originalMedia.isNotEmpty) ...[
                const SizedBox(height: 16),
                _section(
                  title: 'Original Job Attachments',
                  child: _imageGallery(
                    sheet.originalMedia
                        .where((media) => media.mediaType == 'image')
                        .toList(),
                  ),
                ),
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context, bool isCompletion) {
    final status = sheet.confirmationStatus.toLowerCase();

    final Color statusColor;
    final IconData statusIcon;
    final String statusTitle;
    final String statusDescription;

    switch (status) {
      case 'confirmed':
        statusColor = WorkerColors.success;
        statusIcon = Icons.verified_rounded;
        statusTitle = 'Confirmed by Employer';
        statusDescription = isCompletion
            ? 'Your work completion sheet has been approved.'
            : 'Your work confirmation sheet has been approved. You can proceed with the work.';
        break;

      case 'changes_requested':
        statusColor = WorkerColors.error;
        statusIcon = Icons.edit_note_rounded;
        statusTitle = 'Changes Requested';
        statusDescription = 'The employer has requested changes to this sheet.';
        break;

      default:
        statusColor = WorkerColors.homePrimary;
        statusIcon = Icons.hourglass_top_rounded;
        statusTitle = 'Awaiting Employer Confirmation';
        statusDescription = isCompletion
            ? 'Your completion sheet has been submitted and is waiting for employer review.'
            : 'Your confirmation sheet has been submitted and is waiting for employer review.';
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(statusIcon, color: statusColor, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  statusTitle,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            statusDescription,
            style: const TextStyle(height: 1.5),
          ),

          const SizedBox(height: 16),

          const Divider(),

          const SizedBox(height: 8),

          Text('Submitted by ${sheet.workerName}'),

          const SizedBox(height: 4),

          Text(
            _formatDate(sheet.submittedAt),
            style: const TextStyle(color: WorkerColors.textSecondary),
          ),

          if (sheet.version > 1) ...[
            const SizedBox(height: 8),
            Text(
              'Submission version: ${sheet.version}',
              style: const TextStyle(color: WorkerColors.textSecondary),
            ),
          ],

          if (_hasText(sheet.employerResponse)) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: statusColor.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Employer Feedback',
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sheet.employerResponse!,
                    style: const TextStyle(height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _imageGallery(List<JobSheetMediaEntity> images) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: images.map((media) {
        return GestureDetector(
          onTap: () => _openImage(media.url),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              media.url,
              width: 140,
              height: 140,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 140,
                height: 140,
                color: WorkerColors.imagePlaceholder,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _section({
    required String title,
    required Widget child,
  }) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WorkerColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WorkerColors.border),
      ),
      child: child,
    );
  }

  Widget _detail(String label, dynamic value) {
    final text = value?.toString().trim() ?? '';

    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: WorkerColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  bool _hasText(dynamic value) {
    return value != null && value.toString().trim().isNotEmpty;
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}  '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openImage(String url) async {
    await _openUrl(url);
  }
}
