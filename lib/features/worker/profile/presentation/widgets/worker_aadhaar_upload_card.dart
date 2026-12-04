
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'package:patch_bro/core/theme/worker/worker_colors.dart';

class WorkerAadhaarUploadCard extends StatelessWidget {
  const WorkerAadhaarUploadCard({
    super.key,
    required this.title,
    required this.description,
    required this.image,
    required this.onTap,
    required this.onRemove,
  });

  final String title;
  final String description;
  final XFile? image;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final hasImage = image != null;

    return InkWell(
      onTap: hasImage ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: WorkerColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasImage
                ? WorkerColors.success.withValues(alpha: 0.5)
                : WorkerColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: WorkerColors.cardShadow,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: WorkerColors.primaryLight,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.credit_card_outlined,
                    color: WorkerColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: WorkerColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: WorkerColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasImage)
                  const Icon(
                    Icons.check_circle,
                    color: WorkerColors.success,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (hasImage)
              _buildImagePreview()
            else
              _buildUploadPlaceholder(),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadPlaceholder() {
    return Container(
      height: 142,
      width: double.infinity,
      decoration: BoxDecoration(
        color: WorkerColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: WorkerColors.border,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_upload_outlined,
            size: 34,
            color: WorkerColors.primary,
          ),
          const SizedBox(height: 8),
          const Text(
            'Upload image',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: WorkerColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap to select from gallery',
            style: TextStyle(
              fontSize: 12,
              color: WorkerColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 170,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(
              File(image!.path),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: WorkerColors.surfaceSecondary,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.image_not_supported_outlined,
                    size: 36,
                    color: WorkerColors.textSecondary,
                  ),
                );
              },
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onRemove,
                  customBorder: const CircleBorder(),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.close,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 14,
                      color: Colors.white,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Image selected',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
