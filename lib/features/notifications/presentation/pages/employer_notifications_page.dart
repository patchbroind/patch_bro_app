import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/employer/employer_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/core/widgets/app_error_view.dart';

import '../../domain/entities/notification_entity.dart';
import '../controllers/notification_inbox_state.dart';
import '../providers/notifications_providers.dart';

class EmployerNotificationsPage extends ConsumerStatefulWidget {
  const EmployerNotificationsPage({super.key});

  @override
  ConsumerState<EmployerNotificationsPage> createState() => _EmployerNotificationsPageState();
}

class _EmployerNotificationsPageState extends ConsumerState<EmployerNotificationsPage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.read(notificationInboxControllerProvider.notifier).initialize();
    });
  }

  Future<void> _refresh() async {
    await ref.read(notificationInboxControllerProvider.notifier).load();
  }

  Future<void> _markAllAsRead() async {
    try {
      await ref.read(notificationInboxControllerProvider.notifier).markAllAsRead();
    } catch (_) {
      if (!mounted) return;

      AppSnackbar.error(context, 'Unable to mark notifications as read.');
    }
  }

  Future<void> _onNotificationTap(NotificationEntity notification) async {
    try {
      await ref.read(notificationInboxControllerProvider.notifier).markAsRead(notification.id);
    } catch (_) {
      if (!mounted) return;

      AppSnackbar.error(context, 'Unable to update notification.');
    }

    // Employer-specific notification navigation
    // will be connected in a later step.
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationInboxControllerProvider);

    return Scaffold(
      backgroundColor: EmployerColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (state.unreadCount > 0)
            TextButton(
              onPressed: state.isMarkingAllRead ? null : _markAllAsRead,
              child: state.isMarkingAllRead
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: EmployerColors.primary,
                      ),
                    )
                  : const Text(
                      'Read all',
                      style: TextStyle(color: EmployerColors.primary, fontWeight: FontWeight.w600),
                    ),
            ),
        ],
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(NotificationInboxState state) {
    if (state.isLoading && !state.hasNotifications) {
      return const Center(child: CircularProgressIndicator(color: EmployerColors.primary));
    }

    if (state.isFailure && !state.hasNotifications) {
      return AppErrorView(
        title: 'Unable to load notifications',
        message: state.errorMessage ?? 'Please check your connection and try again.',
        icon: Icons.notifications_off_outlined,
        onRetry: () {
          ref.read(notificationInboxControllerProvider.notifier).load();
        },
      );
    }

    if (!state.hasNotifications) {
      return RefreshIndicator(
        color: EmployerColors.primary,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.30),
            Icon(
              Icons.notifications_none_rounded,
              size: 64,
              color: EmployerColors.textSecondary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'No notifications yet',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                'Job updates and other important\nnotifications will appear here.',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: EmployerColors.textSecondary),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: EmployerColors.primary,
      onRefresh: _refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: state.notifications.length,
        separatorBuilder: (_, _) => const Divider(height: 1, color: EmployerColors.divider),
        itemBuilder: (context, index) {
          final notification = state.notifications[index];

          return _EmployerNotificationTile(
            notification: notification,
            onTap: () => _onNotificationTap(notification),
          );
        },
      ),
    );
  }
}

class _EmployerNotificationTile extends StatelessWidget {
  const _EmployerNotificationTile({required this.notification, required this.onTap});

  final NotificationEntity notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primaryColor = EmployerColors.primary;

    return Material(
      color: notification.isRead ? EmployerColors.surface : primaryColor.withValues(alpha: 0.06),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(_icon, color: primaryColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: notification.isRead ? FontWeight.w600 : FontWeight.w800,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 5, left: 8),
                            decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notification.message,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: EmployerColors.textSecondary),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _formatDate(notification.createdAt),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: EmployerColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData get _icon {
    switch (notification.type) {
      case 'job_invitation':
        return Icons.work_outline_rounded;
      case 'job_cancelled':
        return Icons.cancel_outlined;
      case 'message':
        return Icons.chat_bubble_outline_rounded;
      case 'payment':
        return Icons.account_balance_wallet_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return 'Just now';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} hr ago';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} day'
          '${difference.inDays == 1 ? '' : 's'} ago';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
