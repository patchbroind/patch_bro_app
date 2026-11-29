import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/features/employer/jobs/presentation/controllers/job_sheet_review_controller.dart';

import 'package:patch_bro/features/job_sheets/presentation/pages/job_sheet_view_page.dart';
import 'package:patch_bro/features/job_sheets/presentation/providers/job_sheet_providers.dart';

class EmployerJobSheetReviewSection extends ConsumerWidget {
  const EmployerJobSheetReviewSection({
    super.key,
    required this.jobId,
  });

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sheetAsync = ref.watch(workConfirmationSheetProvider(jobId));
    final reviewState = ref.watch(jobSheetReviewControllerProvider(jobId));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.assignment_outlined),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Work Confirmation Sheet',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            sheetAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, _) => Text(
                'Unable to load Work Confirmation Sheet.\n$error',
              ),
              data: (sheet) {
                if (sheet == null) {
                  return const Text(
                    'The worker has not submitted the Work Confirmation Sheet yet.',
                  );
                }

                final status = sheet.confirmationStatus;

                final statusLabel = switch (status) {
                  'confirmed' => 'Confirmed',
                  'changes_requested' => 'Changes Requested',
                  _ => 'Pending Employer Review',
                };

                final statusColor = switch (status) {
                  'confirmed' => Colors.green,
                  'changes_requested' => Colors.orange,
                  _ => Colors.blue,
                };

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      sheet.workSummary,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => JobSheetViewPage(
                              jobId: jobId,
                              sheetType: 'work_confirmation',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('View Full Sheet'),
                    ),

                    if (status == 'pending') ...[
                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: reviewState.isLoading
                              ? null
                              : () => _confirmSheet(context, ref),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Confirm Work'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: reviewState.isLoading
                              ? null
                              : () => _requestChanges(context, ref),
                          icon: const Icon(Icons.edit_note),
                          label: const Text('Request Changes'),
                        ),
                      ),
                    ],

                    if (status == 'changes_requested' &&
                        sheet.employerResponse != null &&
                        sheet.employerResponse!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Previous feedback:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(sheet.employerResponse!),
                    ],

                    if (reviewState.isLoading) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                    ],

                    if (reviewState.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        reviewState.errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Work'),
          content: const Text(
            'Have you reviewed the Work Confirmation Sheet? '
            'Confirming allows the worker to start the job.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final success = await ref
        .read(jobSheetReviewControllerProvider(jobId).notifier)
        .review(
          sheetType: 'work_confirmation',
          action: 'confirm',
        );

    if (!context.mounted) return;

    if (success) {
      _refreshProviders(ref);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Work Confirmation Sheet confirmed successfully.'),
        ),
      );
    }
  }

  Future<void> _requestChanges(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final messageController = TextEditingController();

    final message = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Request Changes'),
          content: TextField(
            controller: messageController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Explain what needs to be corrected...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final text = messageController.text.trim();

                if (text.length < 3) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a reason.'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, text);
              },
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );

    messageController.dispose();

    if (message == null || !context.mounted) return;

    final success = await ref
        .read(jobSheetReviewControllerProvider(jobId).notifier)
        .review(
          sheetType: 'work_confirmation',
          action: 'request_changes',
          message: message,
        );

    if (!context.mounted) return;

    if (success) {
      _refreshProviders(ref);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Changes requested successfully.'),
        ),
      );
    }
  }

  void _refreshProviders(WidgetRef ref) {
    ref.invalidate(workConfirmationSheetProvider(jobId));

    ref.invalidate(jobSheetProvider(jobId));

    ref.invalidate(jobSheetReviewControllerProvider(jobId));
  }
}