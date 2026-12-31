import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../data/models/phase8_models.dart';
import '../data/phase8_repository.dart';
import 'providers/orders_providers.dart';

/// Shared yellow-to-white gradient shell used across Phase 8 screens.
class Phase8Scaffold extends StatelessWidget {
  const Phase8Scaffold({
    super.key,
    required this.title,
    required this.body,
    this.trailing,
  });

  final String title;
  final Widget body;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.22, 0.34],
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
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 12, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                      icon: const Icon(
                        Icons.chevron_left,
                        size: 28,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                    SizedBox(width: 48, child: trailing),
                  ],
                ),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// Clean native bottom sheet for cancelling an order (replaces Figma `281:6235`
/// Payment-screen clone logged in `PROJECT_DOC.md` **G12**).
Future<bool?> showCancelOrderSheet(
  BuildContext context,
  WidgetRef ref,
  int orderId,
) {
  final reasons = const [
    'Changed my mind',
    'Ordered by mistake',
    'Delivery time is too long',
    'Other',
  ];
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      String selected = reasons.first;
      bool busy = false;
      return StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cancel order?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.labelPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose a reason so we can improve your experience.',
                  style: AppTypography.bodySecondary,
                ),
                const SizedBox(height: 12),
                for (final r in reasons)
                  InkWell(
                    onTap: () => setModalState(() => selected = r),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            selected == r
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: selected == r
                                ? AppColors.actionPrimary
                                : AppColors.gray2,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            r,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            setModalState(() => busy = true);
                            try {
                              await ref
                                  .read(phase8RepositoryProvider)
                                  .cancelOrder(orderId, reason: selected);
                              ref.invalidate(ordersListProvider);
                              ref.invalidate(activeOrdersProvider);
                              ref.invalidate(orderDetailProvider(orderId));
                              if (ctx.mounted) Navigator.pop(ctx, true);
                            } on ApiException catch (e) {
                              setModalState(() => busy = false);
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(e.message),
                                  backgroundColor:
                                      AppColors.textDangerAccessible,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.textDangerAccessible,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Confirm cancellation',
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
        ),
      );
    },
  );
}

Future<void> rescheduleOrderWithFeedback(
  BuildContext context,
  WidgetRef ref,
  int orderId,
  String scheduledFor,
) async {
  try {
    await ref
        .read(phase8RepositoryProvider)
        .rescheduleOrder(orderId, scheduledFor: scheduledFor);
    ref.invalidate(ordersListProvider);
    ref.invalidate(activeOrdersProvider);
    ref.invalidate(orderDetailProvider(orderId));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Order rescheduled.')),
    );
  } on ApiException catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.message),
        backgroundColor: AppColors.textDangerAccessible,
      ),
    );
  }
}

/// Modal bottom sheet supporting both `POST /orders/{id}/rating` and
/// `POST /orders/{id}/pickup-rating`.
Future<bool?> showOrderRatingSheet(
  BuildContext context,
  WidgetRef ref, {
  required int orderId,
  bool isPickup = false,
}) {
  final commentCtrl = TextEditingController();
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      int stars = 5;
      bool busy = false;
      return StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isPickup ? 'Rate your pickup' : 'Rate your order',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.labelPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        onPressed: () => setModalState(() => stars = i),
                        icon: Icon(
                          i <= stars ? Icons.star : Icons.star_border,
                          size: 34,
                          color: i <= stars
                              ? const Color(0xFFF5A623)
                              : AppColors.gray2,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: commentCtrl,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: InputDecoration(
                    hintText: 'Share a quick comment (optional)',
                    filled: true,
                    fillColor: const Color(0xFFF2F2F7),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            setModalState(() => busy = true);
                            try {
                              final repo = ref.read(phase8RepositoryProvider);
                              if (isPickup) {
                                await repo.ratePickupOrder(
                                  orderId: orderId,
                                  rating: stars,
                                  comment: commentCtrl.text,
                                );
                              } else {
                                await repo.rateOrder(
                                  orderId: orderId,
                                  overall: stars,
                                  comment: commentCtrl.text,
                                );
                              }
                              ref.invalidate(ordersListProvider);
                              ref.invalidate(orderDetailProvider(orderId));
                              if (ctx.mounted) Navigator.pop(ctx, true);
                            } on ApiException catch (e) {
                              setModalState(() => busy = false);
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(e.message),
                                  backgroundColor:
                                      AppColors.textDangerAccessible,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.actionPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Submit rating',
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
        ),
      );
    },
  );
}

/// Order Confirmed screen matching Figma `5:12580` (Delivery & Catering pickup).
class OrderConfirmedScreen extends ConsumerWidget {
  const OrderConfirmedScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  final int orderId;
  final OrderModel? initialOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = initialOrder != null
        ? AsyncData(initialOrder!)
        : ref.watch(orderDetailProvider(orderId));

    return Phase8Scaffold(
      title: 'Order confirmed',
      body: orderAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Center(
          child: Text(err.toString(), style: AppTypography.errorCaption),
        ),
        data: (order) => SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.actionPrimary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 46,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Order confirmed',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order.isCatering
                          ? 'Your catering order has been received.'
                          : 'We have received your order.',
                      style: const TextStyle(fontSize: 13, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _DetailCard(
                rows: [
                  ('Order #', order.displayNumber),
                  (
                    'Method',
                    order.isCatering
                        ? 'Catering ${order.fulfillment}'
                        : (order.isPickup ? 'Pickup' : 'Delivery'),
                  ),
                  if (order.addressSummary != null && !order.isPickup)
                    ('Delivering to', order.addressSummary!),
                  if (order.storeName != null && order.isPickup)
                    ('Pickup location', order.storeName!),
                  if (order.scheduledFor != null)
                    ('Scheduled', order.scheduledFor!),
                  if (order.paymentMethod != null)
                    ('Payment', order.paymentMethod!.toUpperCase()),
                  (
                    'Total',
                    '\$${order.totals.total.toStringAsFixed(2)}',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => context.go('/orders/${order.id}/status'),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.actionPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'Track order',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () => context.go('/orders/${order.id}'),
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
      ),
    );
  }
}

/// Live Order Status screen with `If-None-Match` (`ETag` / `304`) polling
/// matching Figma `5:12580` status & exception states.
class OrderStatusScreen extends ConsumerStatefulWidget {
  const OrderStatusScreen({super.key, required this.orderId});

  final int orderId;

  @override
  ConsumerState<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends ConsumerState<OrderStatusScreen> {
  Timer? _timer;
  String? _etag;
  OrderModel? _order;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    try {
      final order = await ref
          .read(phase8RepositoryProvider)
          .getOrderDetail(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _poll() async {
    if (_order?.isTerminal == true) {
      _timer?.cancel();
      return;
    }
    try {
      final poll = await ref
          .read(phase8RepositoryProvider)
          .pollOrderStatus(widget.orderId, etag: _etag);
      _etag = poll.etag ?? _etag;
      if (!poll.notModified && mounted) {
        await _loadInitial();
      }
    } catch (_) {
      // Keep current state silently on transient poll errors.
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;

    return Phase8Scaffold(
      title: 'Order status',
      trailing: IconButton(
        onPressed: _loadInitial,
        icon: const Icon(Icons.refresh, color: AppColors.labelPrimary),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.actionPrimary),
            )
          : _error != null || order == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _error ?? 'Order not found.',
                  textAlign: TextAlign.center,
                  style: AppTypography.errorCaption,
                ),
              ),
            )
          : SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  _StatusHeroBanner(order: order),
                  const SizedBox(height: 14),
                  _DetailCard(
                    rows: [
                      ('Order #', order.displayNumber),
                      ('Status', order.statusLabel),
                      if (order.driverName != null)
                        (
                          'Driver',
                          order.driverVehicle != null
                              ? '${order.driverName} \u00B7 ${order.driverVehicle}'
                              : order.driverName!,
                        ),
                      if (order.stopsAway != null)
                        ('Stops away', '${order.stopsAway}'),
                      if (order.etaLabel != null) ('Estimated arrival', order.etaLabel!),
                      if (order.deliveryAttempts != null &&
                          order.deliveryAttempts! > 0)
                        ('Attempts made', '${order.deliveryAttempts}'),
                      if (order.lastAttemptReason != null)
                        ('Reason', order.lastAttemptReason!),
                      if (order.cancelReason != null)
                        ('Reason', order.cancelReason!),
                      ('Total', '\$${order.totals.total.toStringAsFixed(2)}'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (order.canRetryPayment) ...[
                    _PrimaryButton(
                      label: 'Retry payment',
                      onTap: () async {
                        try {
                          final url = (order.retryPaymentUrl != null &&
                                  order.retryPaymentUrl!.isNotEmpty)
                              ? order.retryPaymentUrl
                              : await ref
                                    .read(phase8RepositoryProvider)
                                    .retryOrderPayment(order.id);
                          if (url != null && url.isNotEmpty) {
                            final uri = Uri.tryParse(url);
                            if (uri != null && await canLaunchUrl(uri)) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          }
                        } on ApiException catch (e) {
                          if (!context.mounted) return;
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
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (order.isPickup && order.isActive)
                    _PrimaryButton(
                      label: 'Curbside check-in',
                      onTap: () => context.push(
                        '/orders/${order.id}/curbside',
                        extra: order,
                      ),
                    ),
                  if (order.canRate && !order.hasRating) ...[
                    _PrimaryButton(
                      label: order.isPickup ? 'Rate pickup' : 'Rate order',
                      onTap: () async {
                        final rated = await showOrderRatingSheet(
                          context,
                          ref,
                          orderId: order.id,
                          isPickup: order.isPickup,
                        );
                        if (rated == true) _loadInitial();
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (order.isCancelled || order.returnedToStore) ...[
                    _PrimaryButton(
                      label: 'View refund status',
                      onTap: () => context.push('/orders/${order.id}/refund'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  _SecondaryButton(
                    label: 'View receipt',
                    onTap: () => context.push('/orders/${order.id}/receipt'),
                  ),
                  const SizedBox(height: 8),
                  _SecondaryButton(
                    label: 'View order details',
                    onTap: () => context.push('/orders/${order.id}'),
                  ),
                  if (order.canCancel) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () async {
                        final done = await showCancelOrderSheet(
                          context,
                          ref,
                          order.id,
                        );
                        if (done == true) _loadInitial();
                      },
                      child: const Text(
                        'Cancel order',
                        style: TextStyle(
                          color: AppColors.textDangerAccessible,
                          fontWeight: FontWeight.w700,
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

class _StatusHeroBanner extends StatelessWidget {
  const _StatusHeroBanner({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final s = order.status.toLowerCase();
    Color bg = const Color(0xFFEAF3FF);
    Color fg = const Color(0xFF1D4ED8);
    IconData icon = Icons.local_shipping_outlined;

    if (order.isCompleted) {
      bg = AppColors.successBannerBg;
      fg = AppColors.actionPrimary;
      icon = Icons.check_circle_outline;
    } else if (order.isCancelled ||
        s == 'driver_cancelled' ||
        s == 'address_issue' ||
        s.contains('failed')) {
      bg = const Color(0xFFFDECEC);
      fg = const Color(0xFFC62828);
      icon = Icons.cancel_outlined;
    } else if (s.contains('delay') ||
        s == 'customer_unreachable' ||
        s == 'no_driver') {
      bg = const Color(0xFFFFF8DB);
      fg = const Color(0xFFB45309);
      icon = Icons.schedule;
    } else if (s == 'returned') {
      bg = const Color(0xFFF2F2F7);
      fg = AppColors.labelPrimary;
      icon = Icons.assignment_return_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 34, color: fg),
          const SizedBox(height: 8),
          Text(
            order.statusLabel,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
          if (order.statusMessage != null &&
              order.statusMessage!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              order.statusMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: fg.withValues(alpha: 0.85)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Full Order Detail screen (items, pending substitutions, actions).
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailProvider(orderId));

    return Phase8Scaffold(
      title: 'Order details',
      body: orderAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Center(
          child: Text(err.toString(), style: AppTypography.errorCaption),
        ),
        data: (order) => SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _DetailCard(
                rows: [
                  ('Order #', order.displayNumber),
                  ('Status', order.statusLabel),
                  ('Fulfillment', order.isPickup ? 'Pickup' : 'Delivery'),
                  if (order.scheduledFor != null)
                    ('Scheduled', order.scheduledFor!),
                  ('Total', '\$${order.totals.total.toStringAsFixed(2)}'),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Items (${order.items.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 8),
              for (final item in order.items) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.quantity.round()}x ${item.name}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.labelPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '\$${item.lineTotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                        ],
                      ),
                      if (item.selectedOptions.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          item.selectedOptions.map((o) => o.name).join(', '),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.labelVibrantSecondary,
                          ),
                        ),
                      ],
                      if (item.needsSubstitutionAction) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 36,
                          child: ElevatedButton(
                            onPressed: () => context.push(
                              '/orders/${order.id}/items/${item.id}/substitution',
                              extra: item,
                            ),
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              backgroundColor: const Color(0xFFFFF8DB),
                              foregroundColor: AppColors.brandOliveHeading,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                            ),
                            child: const Text(
                              'Review substitution',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _PrimaryButton(
                label: 'Reorder',
                onTap: () => context.push(
                  '/orders/${order.id}/reorder',
                  extra: order,
                ),
              ),
              const SizedBox(height: 8),
              _SecondaryButton(
                label: 'View receipt',
                onTap: () => context.push('/orders/${order.id}/receipt'),
              ),
              const SizedBox(height: 8),
              _SecondaryButton(
                label: 'Refund status',
                onTap: () => context.push('/orders/${order.id}/refund'),
              ),
              if (order.isPickup && order.isActive) ...[
                const SizedBox(height: 8),
                _SecondaryButton(
                  label: 'Curbside pickup',
                  onTap: () => context.push(
                    '/orders/${order.id}/curbside',
                    extra: order,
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

/// Order Receipt screen matching Figma Image 5 (`Order receipt`).
class OrderReceiptScreen extends ConsumerStatefulWidget {
  const OrderReceiptScreen({super.key, required this.orderId});

  final int orderId;

  @override
  ConsumerState<OrderReceiptScreen> createState() => _OrderReceiptScreenState();
}

class _OrderReceiptScreenState extends ConsumerState<OrderReceiptScreen> {
  bool _downloading = false;

  Future<void> _downloadPdf() async {
    setState(() => _downloading = true);
    try {
      final bytes = await ref
          .read(phase8RepositoryProvider)
          .downloadReceiptPdf(widget.orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Receipt PDF fetched (${(bytes.length / 1024).toStringAsFixed(1)} KB).',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderDetailProvider(widget.orderId));

    return Phase8Scaffold(
      title: 'Order receipt',
      body: orderAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Center(
          child: Text(err.toString(), style: AppTypography.errorCaption),
        ),
        data: (order) => SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _DetailCard(
                rows: [
                  ('Order #', order.displayNumber),
                  ('Fulfillment', order.isPickup ? 'Pickup' : 'Delivery'),
                  if (order.paymentMethod != null)
                    ('Payment', order.paymentMethod!.toUpperCase()),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Order summary',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 8),
              _DetailCard(
                rows: [
                  ('Subtotal', '\$${order.totals.subtotal.toStringAsFixed(2)}'),
                  (
                    'Delivery fee',
                    '\$${order.totals.deliveryFee.toStringAsFixed(2)}',
                  ),
                  (
                    'Service fee',
                    '\$${order.totals.serviceFee.toStringAsFixed(2)}',
                  ),
                  if (order.totals.discount > 0)
                    (
                      'Discount',
                      '-\$${order.totals.discount.toStringAsFixed(2)}',
                    ),
                  ('Tax', '\$${order.totals.tax.toStringAsFixed(2)}'),
                  ('Final total', '\$${order.totals.total.toStringAsFixed(2)}'),
                ],
              ),
              const SizedBox(height: 18),
              _PrimaryButton(
                label: _downloading ? 'Downloading...' : 'Download receipt',
                onTap: _downloading ? () {} : _downloadPdf,
              ),
              const SizedBox(height: 8),
              _SecondaryButton(
                label: 'Reorder',
                onTap: () => context.push(
                  '/orders/${order.id}/reorder',
                  extra: order,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Refund Status screen matching Figma Image 5 (`Refunds`).
class RefundStatusScreen extends ConsumerWidget {
  const RefundStatusScreen({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refundAsync = ref.watch(orderRefundProvider(orderId));

    return Phase8Scaffold(
      title: 'Refunds',
      body: refundAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Center(
          child: Text(err.toString(), style: AppTypography.errorCaption),
        ),
        data: (refund) {
          final isPending = refund.status == 'pending';
          final isDone = refund.status == 'processed';
          final isFailed = refund.status == 'failed';
          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: isDone
                        ? AppColors.successBannerBg
                        : isFailed
                        ? const Color(0xFFFDECEC)
                        : const Color(0xFFFFF8DB),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        isDone
                            ? Icons.check_circle_outline
                            : isFailed
                            ? Icons.error_outline
                            : Icons.schedule,
                        size: 34,
                        color: isDone
                            ? AppColors.actionPrimary
                            : isFailed
                            ? const Color(0xFFC62828)
                            : const Color(0xFFB45309),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        refund.status == 'none'
                            ? 'No refund requested'
                            : isPending
                            ? 'Refund pending'
                            : isDone
                            ? 'Refund processed'
                            : 'Refund failed',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _DetailCard(
                  rows: [
                    ('Order #', '#$orderId'),
                    ('Amount', '\$${refund.amount.toStringAsFixed(2)}'),
                    if (refund.method != null) ('Destination', refund.method!),
                    if (refund.reason != null) ('Reason', refund.reason!),
                    if (refund.requestedAt != null)
                      ('Requested', refund.requestedAt!),
                    if (refund.processedAt != null)
                      ('Processed', refund.processedAt!),
                  ],
                ),
                const SizedBox(height: 16),
                _SecondaryButton(
                  label: 'View order',
                  onTap: () => context.pop(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rows[i].$1,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.labelVibrantSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.labelPrimary,
                    ),
                  ),
                ),
              ],
            ),
            if (i < rows.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.actionPrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.cardBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.labelPrimary,
          ),
        ),
      ),
    );
  }
}
