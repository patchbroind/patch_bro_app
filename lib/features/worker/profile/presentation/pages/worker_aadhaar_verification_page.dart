import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';

import '../providers/worker_aadhaar_providers.dart';
import '../widgets/worker_aadhaar_upload_card.dart';

class WorkerAadhaarVerificationPage extends ConsumerStatefulWidget {
  const WorkerAadhaarVerificationPage({super.key});

  @override
  ConsumerState<WorkerAadhaarVerificationPage> createState() =>
      _WorkerAadhaarVerificationPageState();
}

class _WorkerAadhaarVerificationPageState
    extends ConsumerState<WorkerAadhaarVerificationPage> {
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.read(workerAadhaarControllerProvider.notifier).loadStatus();
    });
  }

  // ============================================================
  // PICK IMAGE
  // ============================================================

  Future<void> _pickImage({required bool isFront}) async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 2000,
        maxHeight: 2000,
      );

      if (!mounted || image == null) return;

      final size = await image.length();

      if (size == 0 && mounted) {
        AppSnackbar.error(context, 'The selected image is empty.');
        return;
      }

      if (size > 5 * 1024 * 1024 && mounted) {
        AppSnackbar.error(context, 'Image size must be 5 MB or smaller.');
        return;
      }

      if (isFront) {
        ref.read(workerAadhaarControllerProvider.notifier).setFrontImage(image);
      } else {
        ref.read(workerAadhaarControllerProvider.notifier).setBackImage(image);
      }
    } catch (error) {
      if (!mounted) return;

      AppSnackbar.error(context, 'Unable to select image. Please try again.');
    }
  }

  // ============================================================
  // SUBMIT
  // ============================================================

  Future<void> _submit() async {
    final success = await ref
        .read(workerAadhaarControllerProvider.notifier)
        .submitAadhaar();

    if (!mounted) return;

    if (success) {
      AppSnackbar.success(
        context,
        'Aadhaar submitted successfully for verification.',
      );
    } else {
      final error = ref.read(workerAadhaarControllerProvider).errorMessage;

      if (error != null) {
        AppSnackbar.error(context, error);
      }
    }
  }

  // ============================================================
  // STATUS CONFIGURATION
  // ============================================================

  Color _statusColor(String status) {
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

  IconData _statusIcon(String status) {
    switch (status) {
      case 'verified':
        return Icons.verified_rounded;
      case 'pending':
        return Icons.hourglass_top_rounded;
      case 'rejected':
        return Icons.cancel_outlined;
      default:
        return Icons.shield_outlined;
    }
  }

  String _statusTitle(String status) {
    switch (status) {
      case 'verified':
        return 'Aadhaar Verified';
      case 'pending':
        return 'Verification Pending';
      case 'rejected':
        return 'Verification Rejected';
      default:
        return 'Verify Your Identity';
    }
  }

  String _statusDescription(String status) {
    switch (status) {
      case 'verified':
        return 'Your Aadhaar card has been successfully verified.';
      case 'pending':
        return 'Your documents have been submitted and are waiting for review.';
      case 'rejected':
        return 'Your Aadhaar verification was rejected. Please check the reason and submit again.';
      default:
        return 'Upload both sides of your Aadhaar card to verify your identity on PatchBro.';
    }
  }

  // ============================================================
  // STATUS CARD
  // ============================================================

  Widget _buildStatusCard(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_statusIcon(status), color: color, size: 27),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _statusTitle(status),
                  style: TextStyle(
                    color: color,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _statusDescription(status),
                  style: const TextStyle(
                    color: WorkerColors.textSecondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // REJECTION REASON
  // ============================================================

  Widget _buildRejectionReason(String? reason) {
    if (reason == null || reason.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WorkerColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline, color: WorkerColors.error, size: 19),
              SizedBox(width: 8),
              Text(
                'Reason for rejection',
                style: TextStyle(
                  color: WorkerColors.error,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            reason,
            style: const TextStyle(
              color: WorkerColors.textPrimary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workerAadhaarControllerProvider);
    final verification = state.verification;

    final status = verification.status;

    final isLocked = verification.isPending || verification.isVerified;

    return Scaffold(
      backgroundColor: WorkerColors.background,
      appBar: AppBar(
        title: const Text('ID Verification'),
        backgroundColor: WorkerColors.background,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: state.isLoading
            ? const Center(
                child: CircularProgressIndicator(color: WorkerColors.primary),
              )
            : RefreshIndicator(
                color: WorkerColors.primary,
                onRefresh: () => ref
                    .read(workerAadhaarControllerProvider.notifier)
                    .loadStatus(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    _buildStatusCard(status),

                    const SizedBox(height: 24),

                    if (verification.isRejected) ...[
                      _buildRejectionReason(verification.rejectionReason),
                      const SizedBox(height: 24),
                    ],

                    if (!isLocked) ...[
                      const Text(
                        'Aadhaar Card',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: WorkerColors.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 6),

                      const Text(
                        'Upload clear images of the front and back sides of your Aadhaar card.',
                        style: TextStyle(
                          fontSize: 13,
                          color: WorkerColors.textSecondary,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 20),

                      WorkerAadhaarUploadCard(
                        title: 'Front Side',
                        description: 'Upload Aadhaar front side',
                        image: state.frontImage,
                        onTap: () => _pickImage(isFront: true),
                        onRemove: () => ref
                            .read(workerAadhaarControllerProvider.notifier)
                            .removeFrontImage(),
                      ),

                      const SizedBox(height: 16),

                      WorkerAadhaarUploadCard(
                        title: 'Back Side',
                        description: 'Upload Aadhaar back side',
                        image: state.backImage,
                        onTap: () => _pickImage(isFront: false),
                        onRemove: () => ref
                            .read(workerAadhaarControllerProvider.notifier)
                            .removeBackImage(),
                      ),

                      const SizedBox(height: 20),

                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: WorkerColors.surfaceSecondary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.lock_outline,
                              size: 20,
                              color: WorkerColors.textSecondary,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Your Aadhaar images are securely stored and used only for identity verification. Do not upload any other document.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: WorkerColors.textSecondary,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 26),

                      AppPrimaryButton(
                        label: verification.isRejected
                            ? 'Resubmit Aadhaar'
                            : 'Submit for Verification',
                        leadingIcon: const Icon(
                          Icons.verified_user_outlined,
                          color: Colors.white,
                        ),
                        isLoading: state.isSubmitting,
                        backgroundColor: WorkerColors.primary,
                        onPressed: state.canSubmit ? _submit : null,
                      ),

                      const SizedBox(height: 12),

                      Center(
                        child: Text(
                          'Both front and back images are required.',
                          style: TextStyle(
                            fontSize: 12,
                            color: WorkerColors.textSecondary,
                          ),
                        ),
                      ),
                    ],

                    if (verification.isPending) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'You will be notified when your Aadhaar verification is reviewed.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: WorkerColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],

                    if (verification.isVerified) ...[
                      const SizedBox(height: 16),
                      const Center(
                        child: Icon(
                          Icons.verified,
                          color: WorkerColors.success,
                          size: 54,
                        ),
                      ),
                    ],

                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        state.errorMessage!,
                        style: const TextStyle(
                          color: WorkerColors.error,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
