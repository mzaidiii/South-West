import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../data/models/phase8_models.dart';
import 'order_detail_screens.dart';
import 'providers/orders_providers.dart';

/// Main **Orders** tab strictly matching Figma `5:12580`:
/// - Guest sign-in gate
/// - `Your orders will show up here` empty state
/// - `You are offline` retry state
/// - Active order tracking banner + 6-dot progress indicator
/// - Upcoming catering orders (`Cancel` / `Reschedule`)
/// - Order history (`Reorder` / `Rate order`)
/// - Skips marketplace partner tracking cards (`G6`: not in v1).
class OrdersTabScreen extends ConsumerStatefulWidget {
  const OrdersTabScreen({super.key});

  @override
  ConsumerState<OrdersTabScreen> createState() => _OrdersTabScreenState();
}

class _OrdersTabScreenState extends ConsumerState<OrdersTabScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(activeOrdersProvider);
    ref.invalidate(ordersListProvider);
    await Future.wait([
      ref.read(activeOrdersProvider.future).catchError((_) => <OrderModel>[]),
      ref.read(ordersListProvider.future).catchError((_) => <OrderModel>[]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isAuth = ref.watch(authControllerProvider).isAuthenticated;
    final activeAsync = ref.watch(activeOrdersProvider);
    final ordersAsync = ref.watch(ordersListProvider);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.24, 0.38],
          colors: [
            AppColors.tileAccentYellow,
            AppColors.brandYellowBg,
            AppColors.surfaceWhite,
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Orders', style: AppTypography.screenTitle),
                  ),
                  if (isAuth)
                    TextButton(
                      onPressed: () => context.push('/orders/history'),
                      child: const Text(
                        'History',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.actionPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (isAuth)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search,
                        size: 19,
                        color: AppColors.labelVibrantSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onSubmitted: (v) => ref
                              .read(ordersSearchQueryProvider.notifier)
                              .setQuery(v),
                          textInputAction: TextInputAction.search,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            hintText: 'Search orders, order #, or status...',
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: AppColors.labelVibrantSecondary,
                            ),
                          ),
                        ),
                      ),
                      if (_searchCtrl.text.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            ref
                                .read(ordersSearchQueryProvider.notifier)
                                .setQuery('');
                          },
                          child: const Icon(
                            Icons.close,
                            size: 18,
                            color: AppColors.gray2,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: !isAuth
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(32, 24, 32, 110),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: const BoxDecoration(
                                color: AppColors.successBannerBg,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.shopping_bag_outlined,
                                size: 32,
                                color: AppColors.actionPrimary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Sign in to view your orders',
                              textAlign: TextAlign.center,
                              style: AppTypography.sheetHeading,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Track live deliveries, manage catering orders, and reorder past favorites.',
                              textAlign: TextAlign.center,
                              style: AppTypography.bodySecondary,
                            ),
                            const SizedBox(height: 20),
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
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                ),
                                child: const Text(
                                  'Sign in / Sign up',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ordersAsync.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.actionPrimary,
                        ),
                      ),
                      error: (err, _) => Center(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(32, 24, 32, 110),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.wifi_off_rounded,
                                size: 40,
                                color: AppColors.labelVibrantSecondary,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Could not load orders',
                                style: AppTypography.compactTitle,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                err.toString(),
                                textAlign: TextAlign.center,
                                style: AppTypography.errorCaption,
                              ),
                              const SizedBox(height: 14),
                              TextButton.icon(
                                onPressed: _refresh,
                                icon: const Icon(
                                  Icons.refresh,
                                  color: AppColors.actionPrimary,
                                ),
                                label: const Text(
                                  'Try again',
                                  style: TextStyle(
                                    color: AppColors.actionPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      data: (allOrders) {
                        final activeFromPoll =
                            activeAsync.asData?.value ?? const <OrderModel>[];
                        final activeList = activeFromPoll.isNotEmpty
                            ? activeFromPoll
                            : allOrders.where((o) => o.isActive).toList();
                        final upcomingCatering = activeList
                            .where((o) => o.isCatering)
                            .toList();
                        final liveOrders = activeList
                            .where((o) => !o.isCatering)
                            .toList();
                        final historyOrders = allOrders
                            .where((o) => !o.isActive)
                            .toList();

                        if (liveOrders.isEmpty &&
                            upcomingCatering.isEmpty &&
                            historyOrders.isEmpty) {
                          return RefreshIndicator(
                            color: AppColors.actionPrimary,
                            onRefresh: _refresh,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                32,
                                80,
                                32,
                                110,
                              ),
                              children: [
                                Center(
                                  child: Container(
                                    width: 96,
                                    height: 96,
                                    decoration: BoxDecoration(
                                      color: AppColors.successBannerBg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 44,
                                      color: AppColors.actionPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                const Text(
                                  'Your orders will show up here',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.labelPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Looks like you haven\'t placed an order yet. Browse our fresh, local selection to get started.',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodySecondary,
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        context.push('/search?type=all'),
                                    style: ElevatedButton.styleFrom(
                                      elevation: 0,
                                      backgroundColor: AppColors.actionPrimary,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.pill,
                                        ),
                                      ),
                                    ),
                                    child: const Text(
                                      'Start shopping',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return RefreshIndicator(
                          color: AppColors.actionPrimary,
                          onRefresh: _refresh,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                            children: [
                              for (final order in liveOrders) ...[
                                _ActiveOrderCard(
                                  order: order,
                                  onTap: () =>
                                      context.push('/orders/${order.id}/status'),
                                  onCurbside: order.isPickup
                                      ? () => context.push(
                                          '/orders/${order.id}/curbside',
                                          extra: order,
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 14),
                              ],

                              if (upcomingCatering.isNotEmpty) ...[
                                const Text(
                                  'Upcoming',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.labelPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                for (final cat in upcomingCatering) ...[
                                  _UpcomingCateringCard(
                                    order: cat,
                                    onTap: () =>
                                        context.push('/orders/${cat.id}'),
                                    onCancel: cat.canCancel
                                        ? () async {
                                            final done =
                                                await showCancelOrderSheet(
                                                  context,
                                                  ref,
                                                  cat.id,
                                                );
                                            if (done == true) _refresh();
                                          }
                                        : null,
                                    onReschedule: cat.canReschedule
                                        ? () async {
                                            final picked =
                                                await context.push<String>(
                                                  '/checkout/pickup-slots',
                                                );
                                            if (picked != null &&
                                                context.mounted) {
                                              await rescheduleOrderWithFeedback(
                                                context,
                                                ref,
                                                cat.id,
                                                picked,
                                              );
                                              _refresh();
                                            }
                                          }
                                        : null,
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                const SizedBox(height: 6),
                              ],

                              if (historyOrders.isNotEmpty) ...[
                                const Text(
                                  'Order history',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.labelPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                for (final past in historyOrders) ...[
                                  _OrderHistoryCard(
                                    order: past,
                                    onTap: () =>
                                        context.push('/orders/${past.id}'),
                                    onReorder: () => context.push(
                                      '/orders/${past.id}/reorder',
                                      extra: past,
                                    ),
                                    onRate: past.canRate && !past.hasRating
                                        ? () async {
                                            final rated =
                                                await showOrderRatingSheet(
                                                  context,
                                                  ref,
                                                  orderId: past.id,
                                                  isPickup: past.isPickup,
                                                );
                                            if (rated == true) _refresh();
                                          }
                                        : null,
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveOrderCard extends StatelessWidget {
  const _ActiveOrderCard({
    required this.order,
    required this.onTap,
    this.onCurbside,
  });

  final OrderModel order;
  final VoidCallback onTap;
  final VoidCallback? onCurbside;

  @override
  Widget build(BuildContext context) {
    final step = order.progressStep;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.actionPrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_shipping_outlined,
                    color: Colors.white,
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.statusLabel,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Order ${order.displayNumber}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (order.etaMinutes != null)
                    Column(
                      children: [
                        Text(
                          '${order.etaMinutes}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          'min',
                          style: TextStyle(fontSize: 10, color: Colors.white70),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // 6-dot progress bar matching Figma `5:12580`
            Row(
              children: [
                for (var i = 1; i <= 6; i++) ...[
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: i <= step
                          ? AppColors.actionPrimary
                          : AppColors.gray5,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (i < 6)
                    Expanded(
                      child: Container(
                        height: 3,
                        color: i < step
                            ? AppColors.actionPrimary
                            : AppColors.gray5,
                      ),
                    ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.isPickup ? 'Pickup at' : 'Delivering to',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                      Text(
                        order.isPickup
                            ? (order.storeName ?? 'Selected Store')
                            : (order.addressSummary ??
                                  order.recipientName ??
                                  'Delivery address'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (order.etaLabel != null)
                  Text(
                    order.etaLabel!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.actionPrimary,
                    ),
                  ),
              ],
            ),
            if (onCurbside != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 38,
                child: OutlinedButton(
                  onPressed: onCurbside,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.actionPrimary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'Curbside check-in',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.actionPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UpcomingCateringCard extends StatelessWidget {
  const _UpcomingCateringCard({
    required this.order,
    required this.onTap,
    this.onCancel,
    this.onReschedule,
  });

  final OrderModel order;
  final VoidCallback onTap;
  final VoidCallback? onCancel;
  final VoidCallback? onReschedule;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.successBannerBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.room_service_outlined,
                    color: AppColors.actionPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catering \u2022 ${order.displayNumber}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      Text(
                        order.scheduledFor ?? order.statusLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (onCancel != null || onReschedule != null) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onCancel != null)
                    TextButton(
                      onPressed: onCancel,
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: AppColors.textDangerAccessible,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (onReschedule != null)
                    ElevatedButton(
                      onPressed: onReschedule,
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: AppColors.actionPrimary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      ),
                      child: const Text(
                        'Reschedule',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderHistoryCard extends StatelessWidget {
  const _OrderHistoryCard({
    required this.order,
    required this.onTap,
    required this.onReorder,
    this.onRate,
  });

  final OrderModel order;
  final VoidCallback onTap;
  final VoidCallback onReorder;
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final firstTitle = order.items.isNotEmpty
        ? order.items.first.name
        : 'Order ${order.displayNumber}';
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.fillVibrantTertiary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.receipt_long_outlined,
                    size: 20,
                    color: AppColors.labelSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        firstTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '\$${order.totals.total.toStringAsFixed(2)} \u2022 ${order.statusLabel}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: onReorder,
                    child: const Text(
                      'Reorder',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.actionPrimary,
                      ),
                    ),
                  ),
                ),
                if (onRate != null)
                  Expanded(
                    child: TextButton(
                      onPressed: onRate,
                      child: const Text(
                        'Rate order',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
