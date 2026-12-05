
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/widgets/profile_avatar_widget.dart';

import '../providers/worker_avatar_providers.dart';
import '../providers/worker_profile_providers.dart';

class WorkerAvatarEditor extends ConsumerStatefulWidget {
  const WorkerAvatarEditor({
    super.key,
    required this.name,
    required this.imageUrl,
    this.size = 66,
  });

  final String name;
  final String? imageUrl;
  final double size;

  @override
  ConsumerState<WorkerAvatarEditor> createState() =>
      _WorkerAvatarEditorState();
}

class _WorkerAvatarEditorState
    extends ConsumerState<WorkerAvatarEditor> {
  Future<void> _showOptions() async {
    final avatarState = ref.read(workerAvatarControllerProvider);

    if (avatarState.isUploading) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Profile Picture',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 18),

                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: WorkerColors.primary,
                  ),
                  title: const Text('Choose from Gallery'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _selectAndUpload(ImageSource.gallery);
                  },
                ),

                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: WorkerColors.primary,
                  ),
                  title: const Text('Take a Photo'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _selectAndUpload(ImageSource.camera);
                  },
                ),

                if (widget.imageUrl != null &&
                    widget.imageUrl!.isNotEmpty)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    title: const Text(
                      'Remove Picture',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _confirmRemove();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _selectAndUpload(ImageSource source) async {
    final success = await ref
        .read(workerAvatarControllerProvider.notifier)
        .pickAndUpload(
          source: source,
          currentAvatarUrl: widget.imageUrl,
        );

    if (!mounted) return;

    if (success) {
      await ref
          .read(workerProfileControllerProvider.notifier)
          .loadProfile();

      if (!mounted) return;

      _showMessage('Profile picture updated successfully.');
    } else {
      final error =
          ref.read(workerAvatarControllerProvider).errorMessage;

      if (error != null) {
        _showMessage(error, isError: true);
      }
    }
  }

  Future<void> _confirmRemove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove Profile Picture?'),
          content: const Text(
            'Are you sure you want to remove your profile picture?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Remove',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final success = await ref
        .read(workerAvatarControllerProvider.notifier)
        .removeAvatar(
          currentAvatarUrl: widget.imageUrl,
        );

    if (!mounted) return;

    if (success) {
      await ref
          .read(workerProfileControllerProvider.notifier)
          .loadProfile();

      if (!mounted) return;

      _showMessage('Profile picture removed.');
    } else {
      final error =
          ref.read(workerAvatarControllerProvider).errorMessage;

      if (error != null) {
        _showMessage(error, isError: true);
      }
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? WorkerColors.error
              : WorkerColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final avatarState = ref.watch(workerAvatarControllerProvider);

    return GestureDetector(
      onTap: avatarState.isUploading ? null : _showOptions,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: WorkerColors.primary.withValues(alpha: 0.35),
                width: 2,
              ),
            ),
            child: ClipOval(
              child: avatarState.previewBytes != null
                  ? Image.memory(
                      avatarState.previewBytes!,
                      fit: BoxFit.cover,
                      width: widget.size,
                      height: widget.size,
                    )
                  : ProfileAvatarWidget(
                      size: widget.size,
                      name: widget.name,
                      imageUrl: widget.imageUrl,
                      fallbackColor: WorkerColors.primary,
                    ),
            ),
          ),

          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 25,
              height: 25,
              decoration: BoxDecoration(
                color: WorkerColors.primary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 2,
                ),
              ),
              child: avatarState.isUploading
                  ? const Padding(
                      padding: EdgeInsets.all(5),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 13,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
