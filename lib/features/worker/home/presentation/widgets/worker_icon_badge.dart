
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';

class WorkerIconBadge extends StatelessWidget {
  const WorkerIconBadge({
    super.key,
    required this.icon,
    required this.badgeCount,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final int badgeCount;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: WorkerColors.cardShadow,
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: WorkerColors.textPrimary,
                size: 22,
              ),
            ),
            if (badgeCount > 0)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  decoration: const BoxDecoration(
                    color: WorkerColors.error,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    badgeCount > 99
                        ? '99+'
                        : badgeCount.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: WorkerColors.surface,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}