import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';

class WorkerEliteProgressBanner extends StatelessWidget {
  const WorkerEliteProgressBanner({
    super.key,
    required this.completedCount,
    required this.target,
    required this.progress,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.isElite = false,
  });

  final int completedCount;
  final int target;
  final double progress;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final bool isElite;

  @override
  Widget build(BuildContext context) {
    final hasError = errorMessage != null;

    final title = isElite ? 'Elite Worker Achieved' : 'Elite Worker Progress';

    final remaining = (target - completedCount).clamp(0, target);

    final description = isElite
        ? 'Congratulations! You have reached Elite Worker status.'
        : 'Complete $remaining more works to reach Elite Member and get exclusive benefits!';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: WorkerColors.eliteCardGradient,
          stops: [0.0, 0.42, 0.72, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF006B48).withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: WorkerColors.eliteGold,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: WorkerColors.surface,
                        ),
                      ),
                    ),
                    if (!isLoading && !hasError)
                      Text(
                        '$completedCount / $target',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: WorkerColors.eliteGold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                if (isLoading)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(
                      minHeight: 7,
                      backgroundColor: WorkerColors.surface.withValues(alpha: 0.22),
                      valueColor: AlwaysStoppedAnimation<Color>(WorkerColors.eliteGold),
                    ),
                  )
                else if (hasError)
                  _buildError(context)
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 9,
                      backgroundColor: WorkerColors.surface.withValues(alpha: 0.22),
                      valueColor: const AlwaysStoppedAnimation<Color>(WorkerColors.eliteGold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: WorkerColors.surface.withValues(alpha: 0.9),
                    ),
                  ),
                ],

                if (isLoading) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Loading your Elite progress...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: WorkerColors.surface.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 85,
            child: Image.asset('assets/images/worker/elite_progress_img.png', fit: BoxFit.contain),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          errorMessage ?? 'Unable to load Elite progress.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: WorkerColors.surface.withValues(alpha: 0.95)),
        ),
        if (onRetry != null)
          TextButton.icon(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: WorkerColors.eliteGold,
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Try again'),
          ),
      ],
    );
  }
}
