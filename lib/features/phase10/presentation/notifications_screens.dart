import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../phase8/presentation/order_detail_screens.dart';
import '../data/models/phase10_models.dart';
import '../data/phase10_repository.dart';
import 'providers/phase10_providers.dart';

/// Notifications inbox strictly matching Figma `422:8468`:
/// - Filter pills: `All`, `Orders`, `Promos` (`Rewards` omitted per **G3**)
/// - `New` (unread green dot) and `Earlier` sections
/// - `Mark all read`, swipe-to-delete, and `"You're all caught up"` empty state
class NotificationsInboxScreen extends ConsumerStatefulWidget {
  const NotificationsInboxScreen({super.key});

  @override
  ConsumerState<NotificationsInboxScreen> createState() =>
      _NotificationsInboxScreenState();
}

class _NotificationsInboxScreenState
    extends ConsumerState<NotificationsInboxScreen> {
  String _filter = 'All';

  Future<void> _markAllRead() async {
    try {
      await ref.read(phase10RepositoryProvider).markAllRead();
      ref.invalidate(notificationsListProvider);
      ref.invalidate(unreadNotificationsCountProvider);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  Future<void> _openNotification(AppNotificationModel n) async {
    if (!n.isRead) {
      try {
        await ref.read(phase10RepositoryProvider).markRead(n.id);
        ref.invalidate(notificationsListProvider);
        ref.invalidate(unreadNotificationsCountProvider);
      } catch (_) {}
    }
    if (!mounted) return;
    context.push('/notifications/detail', extra: n);
  }

  @override
  Widget build(BuildContext context) {
    final isAuth = ref.watch(authControllerProvider).isAuthenticated;
    final listAsync = ref.watch(notificationsListProvider);
    const tabs = ['All', 'Orders', 'Promos'];

    return Phase8Scaffold(
      title: 'Notifications',
      trailing: isAuth
          ? IconButton(
              onPressed: () => context.push('/notifications/preferences'),
              icon: const Icon(
                Icons.settings_outlined,
                color: AppColors.labelPrimary,
              ),
            )
          : null,
      body: !isAuth
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Sign in to view notifications',
                      style: AppTypography.sheetHeading,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => context.go('/welcome'),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColors.actionPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: const Text('Sign in'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : listAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: AppColors.actionPrimary,
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(err.toString(), style: AppTypography.errorCaption),
                ),
              ),
              data: (all) {
                final filtered = all.where((n) {
                  if (_filter == 'Orders') return n.isOrderRelated;
                  if (_filter == 'Promos') return n.isPromoRelated;
                  return true;
                }).toList();
                final unread = filtered.where((n) => !n.isRead).toList();
                final earlier = filtered.where((n) => n.isRead).toList();

                return SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                        child: Row(
                          children: [
                            for (final tab in tabs) ...[
                              GestureDetector(
                                onTap: () => setState(() => _filter = tab),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _filter == tab
                                        ? AppColors.actionPrimary
                                        : AppColors.surfaceWhite,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                    border: Border.all(
                                      color: _filter == tab
                                          ? AppColors.actionPrimary
                                          : AppColors.cardBorder,
                                    ),
                                  ),
                                  child: Text(
                                    tab,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _filter == tab
                                          ? Colors.white
                                          : AppColors.labelPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            const Spacer(),
                            if (unread.isNotEmpty)
                              TextButton(
                                onPressed: _markAllRead,
                                child: const Text(
                                  'Mark all read',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.actionPrimary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(32),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 30,
                                        backgroundColor:
                                            AppColors.successBannerBg,
                                        child: Icon(
                                          Icons.check,
                                          size: 30,
                                          color: AppColors.actionPrimary,
                                        ),
                                      ),
                                      SizedBox(height: 14),
                                      Text(
                                        "You're all caught up",
                                        style: AppTypography.sheetHeading,
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'New order updates and offers will show up here.',
                                        textAlign: TextAlign.center,
                                        style: AppTypography.bodySecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : RefreshIndicator(
                                color: AppColors.actionPrimary,
                                onRefresh: () async {
                                  ref.invalidate(notificationsListProvider);
                                  await ref.read(
                                    notificationsListProvider.future,
                                  );
                                },
                                child: ListView(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    4,
                                    16,
                                    28,
                                  ),
                                  children: [
                                    if (unread.isNotEmpty) ...[
                                      Text(
                                        'New (${unread.length})',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.labelPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      for (final n in unread)
                                        _NotificationTile(
                                          item: n,
                                          onTap: () => _openNotification(n),
                                          onDelete: () async {
                                            await ref
                                                .read(
                                                  phase10RepositoryProvider,
                                                )
                                                .deleteNotification(n.id);
                                            ref.invalidate(
                                              notificationsListProvider,
                                            );
                                            ref.invalidate(
                                              unreadNotificationsCountProvider,
                                            );
                                          },
                                        ),
                                      const SizedBox(height: 10),
                                    ],
                                    if (earlier.isNotEmpty) ...[
                                      const Text(
                                        'Earlier',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.labelPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      for (final n in earlier)
                                        _NotificationTile(
                                          item: n,
                                          onTap: () => _openNotification(n),
                                          onDelete: () async {
                                            await ref
                                                .read(
                                                  phase10RepositoryProvider,
                                                )
                                                .deleteNotification(n.id);
                                            ref.invalidate(
                                              notificationsListProvider,
                                            );
                                          },
                                        ),
                                    ],
                                  ],
                                ),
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

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final AppNotificationModel item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isWarning = item.isSubstitutionAction;
    return Dismissible(
      key: ValueKey('notif_${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppColors.textDangerAccessible,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isWarning
                      ? const Color(0xFFFFF8DB)
                      : AppColors.successBannerBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isWarning
                      ? Icons.swap_horiz
                      : item.isPromoRelated
                      ? Icons.local_offer_outlined
                      : Icons.local_shipping_outlined,
                  size: 18,
                  color: isWarning
                      ? const Color(0xFFB45309)
                      : AppColors.actionPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    if (item.body.isNotEmpty)
                      Text(
                        item.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (!item.isRead) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.actionPrimary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.gray2),
            ],
          ),
        ),
      ),
    );
  }
}

/// Notification Detail screen matching Figma `422:8468` (`Notification Detail`).
class NotificationDetailScreen extends ConsumerWidget {
  const NotificationDetailScreen({super.key, required this.notification});

  final AppNotificationModel notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Phase8Scaffold(
      title: 'Notification Detail',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (notification.isSubstitutionAction) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8DB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Action needed before your order is packed.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandOliveHeading,
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Text(
              notification.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.labelPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(notification.body, style: AppTypography.bodySecondary),
            const SizedBox(height: 20),
            if (notification.isSubstitutionAction &&
                notification.orderId != null &&
                notification.itemId != null) ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => context.push(
                    '/orders/${notification.orderId}/items/${notification.itemId}/substitution',
                  ),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.actionPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'Review substitute',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (notification.orderId != null)
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () =>
                      context.push('/orders/${notification.orderId}'),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'View order',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.labelPrimary,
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
