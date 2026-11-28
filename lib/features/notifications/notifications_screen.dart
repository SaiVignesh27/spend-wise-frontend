import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/network/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/sw_ui.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(budgetAlertsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: notifications.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(20),
          children: const [SwSkeletonList(count: 4)],
        ),
        error: (_, __) => SwLoadError(
          message: 'Could not load notifications.',
          onRetry: () => ref.invalidate(budgetAlertsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const _EmptyNotifications();
          }
          final unread = items
              .whereType<Map>()
              .where((item) => item['readAt'] == null)
              .length;
          return RefreshIndicator(
            onRefresh: () => ref.refresh(budgetAlertsProvider.future),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                SwFadeIn(
                  child: Text(
                    unread == 0
                        ? 'You’re all caught up.'
                        : '$unread unread budget ${unread == 1 ? 'alert' : 'alerts'}',
                    style: const TextStyle(
                        color: AppColors.muted, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 12),
                for (final entry in items.indexed)
                  SwFadeIn(
                    index: entry.$1,
                    child: _NotificationCard(
                      notification:
                          Map<String, dynamic>.from(entry.$2 as Map),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NotificationCard extends ConsumerStatefulWidget {
  const _NotificationCard({required this.notification});

  final Map<String, dynamic> notification;

  @override
  ConsumerState<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends ConsumerState<_NotificationCard> {
  bool _markingRead = false;

  Future<void> _markRead() async {
    if (_markingRead || widget.notification['readAt'] != null) return;
    setState(() => _markingRead = true);
    try {
      await ref.read(apiClientProvider).put(
            '/users/me/budgets/alerts/${widget.notification['id']}/read',
          );
      ref.invalidate(budgetAlertsProvider);
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(apiError(error))),
      );
    } finally {
      if (mounted) setState(() => _markingRead = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notification = widget.notification;
    final isRead = notification['readAt'] != null;
    final background = isRead
        ? AppColors.surface
        : AppColors.amber.withValues(alpha: 0.06);
    final accent = isRead ? AppColors.border : AppColors.amber;

    // Colour changes (read state) animate instead of snapping.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(begin: background, end: background),
        duration: const Duration(milliseconds: 350),
        builder: (context, color, _) => SwCard(
          padding: EdgeInsets.zero,
          color: color,
          onTap: isRead || _markingRead ? null : _markRead,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(begin: accent, end: accent),
                    duration: const Duration(milliseconds: 350),
                    builder: (context, barColor, _) =>
                        Container(width: 4, color: barColor),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StatusIcon(isRead: isRead, busy: _markingRead),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${notification['budgetName'] ?? 'Budget'}',
                                    style: TextStyle(
                                        color: isRead
                                            ? AppColors.mutedDark
                                            : AppColors.navy,
                                        fontWeight: isRead
                                            ? FontWeight.w600
                                            : FontWeight.w800)),
                                const SizedBox(height: 4),
                                Text(
                                  'Reached ${notification['thresholdPercentage']}% · ${formatMoney(notification['spentAmount'])} spent',
                                  style: const TextStyle(
                                      color: AppColors.mutedDark),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatDate(notification['createdAt']),
                                  style: const TextStyle(
                                      color: AppColors.muted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          AnimatedScale(
                            scale: isRead ? 0 : 1,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutBack,
                            child: Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(top: 5, left: 8),
                              decoration: const BoxDecoration(
                                  color: AppColors.indigo,
                                  shape: BoxShape.circle),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Swaps between the unread bell, the read check and a spinner while marking.
class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.isRead, required this.busy});

  final bool isRead;
  final bool busy;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: animation,
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: busy
            ? const SizedBox(
                key: ValueKey('busy'),
                width: 40,
                height: 40,
                child: Padding(
                  padding: EdgeInsets.all(10),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : Container(
                key: ValueKey(isRead),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isRead
                      ? AppColors.backgroundAlt
                      : AppColors.amber.withValues(alpha: 0.14),
                ),
                child: Icon(
                  isRead
                      ? Icons.done_all_rounded
                      : Icons.notifications_active_outlined,
                  size: 20,
                  color: isRead ? AppColors.muted : AppColors.amber,
                ),
              ),
      );
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          SwFadeIn(
            child: SwEmptyCard(
              message: 'No notifications yet',
              icon: Icons.notifications_none_rounded,
            ),
          ),
          SizedBox(height: 12),
          SwFadeIn(
            index: 1,
            child: Text(
              'Budget alerts will appear here when your spending reaches the threshold you set.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        ],
      );
}
