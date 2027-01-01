import 'package:material_ui/material_ui.dart';

import 'package:patch_bro/core/theme/worker/worker_colors.dart';

class WorkerProfileMenuCard extends StatelessWidget {
  const WorkerProfileMenuCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WorkerColors.surface,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          decoration: BoxDecoration(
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
          child: Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: WorkerColors.primaryLight,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: WorkerColors.primary, size: 23),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: WorkerColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: WorkerColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              if (trailing != null) ...[trailing!, const SizedBox(width: 6)],

              const Icon(
                Icons.chevron_right_rounded,
                color: WorkerColors.textMuted,
                size: 23,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
