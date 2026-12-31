import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../phase7/presentation/providers/cart_controller.dart';
import '../data/models/phase8_models.dart';
import '../data/phase8_repository.dart';
import 'order_detail_screens.dart';
import 'providers/orders_providers.dart';

/// Order History screen matching Figma `422:8464` (`Order History`).
class ReorderHistoryScreen extends ConsumerWidget {
  const ReorderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersListProvider);

    return Phase8Scaffold(
      title: 'Order History',
      body: ordersAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Center(
          child: Text(err.toString(), style: AppTypography.errorCaption),
        ),
        data: (orders) {
          if (orders.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No past orders yet.',
                  style: AppTypography.bodySecondary,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              for (final order in orders) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => context.push('/orders/${order.id}'),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.successBannerBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.refresh,
                            color: AppColors.actionPrimary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Order ${order.displayNumber}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                              Text(
                                '${order.totalItemQuantity} items \u2022 \$${order.totals.total.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.labelVibrantSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => context.push(
                            '/orders/${order.id}/reorder',
                            extra: order,
                          ),
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: AppColors.actionPrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Reorder',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              const Text(
                'Reorder adds items to your cart at current prices and availability.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.labelVibrantSecondary,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Review Before Adding screen matching Figma `422:8464`.
/// Calls `POST /orders/{id}/reorder/preview` and `POST /orders/{id}/reorder`.
class ReorderPreviewScreen extends ConsumerStatefulWidget {
  const ReorderPreviewScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  final int orderId;
  final OrderModel? initialOrder;

  @override
  ConsumerState<ReorderPreviewScreen> createState() =>
      _ReorderPreviewScreenState();
}

class _ReorderPreviewScreenState extends ConsumerState<ReorderPreviewScreen> {
  late final Future<ReorderPreviewModel> _previewFuture;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _previewFuture = ref
        .read(phase8RepositoryProvider)
        .previewReorder(widget.orderId);
  }

  Future<void> _reorder() async {
    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(phase8RepositoryProvider)
          .reorder(widget.orderId);
      await ref.read(cartControllerProvider.notifier).refresh();
      if (!mounted) return;
      context.pushReplacement(
        '/orders/${widget.orderId}/reorder/added',
        extra: result,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Phase8Scaffold(
      title: 'Review Before Adding',
      body: FutureBuilder<ReorderPreviewModel>(
        future: _previewFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.actionPrimary),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  snapshot.error.toString(),
                  textAlign: TextAlign.center,
                  style: AppTypography.errorCaption,
                ),
              ),
            );
          }
          final preview = snapshot.data ?? const ReorderPreviewModel();
          final availableCount =
              preview.changedPriceLines.length + preview.unchangedLines.length;
          final changedTotal =
              preview.unavailableCount + preview.priceChangedCount;

          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                if (changedTotal > 0) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8DB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF2DF8A)),
                    ),
                    child: Text(
                      '$changedTotal of ${preview.lines.length} items changed since your last order.',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandOliveHeading,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (preview.unavailableLines.isNotEmpty) ...[
                  Text(
                    'Unavailable (${preview.unavailableLines.length})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFC62828),
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final line in preview.unavailableLines)
                    _PreviewLineTile(line: line, badge: 'Unavailable'),
                  const SizedBox(height: 12),
                ],
                if (preview.changedPriceLines.isNotEmpty) ...[
                  Text(
                    'Price changed (${preview.changedPriceLines.length})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandOliveHeading,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final line in preview.changedPriceLines)
                    _PreviewLineTile(line: line, badge: 'Price changed'),
                  const SizedBox(height: 12),
                ],
                if (preview.unchangedLines.isNotEmpty) ...[
                  Text(
                    'Ready to add (${preview.unchangedLines.length})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.actionPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final line in preview.unchangedLines)
                    _PreviewLineTile(line: line),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _reorder,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.actionPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            availableCount > 0
                                ? 'Add $availableCount available items'
                                : 'Add available items',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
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

class _PreviewLineTile extends StatelessWidget {
  const _PreviewLineTile({required this.line, this.badge});

  final ReorderLineModel line;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final priceText = line.priceChanged
        ? 'Was \$${line.oldPrice!.toStringAsFixed(2)} \u2022 Now \$${line.newPrice!.toStringAsFixed(2)}'
        : (line.newPrice != null
              ? '\$${line.newPrice!.toStringAsFixed(2)}'
              : 'Qty ${line.quantity.round()}');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.fillVibrantTertiary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.shopping_basket_outlined,
              size: 18,
              color: AppColors.gray2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
                Text(
                  priceText,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.labelVibrantSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badge == 'Unavailable'
                    ? const Color(0xFFFDECEC)
                    : const Color(0xFFFFF8DB),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: badge == 'Unavailable'
                      ? const Color(0xFFC62828)
                      : AppColors.brandOliveHeading,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Added to Cart confirmation screen matching Figma `422:8464`.
class ReorderAddedScreen extends StatelessWidget {
  const ReorderAddedScreen({super.key, required this.result});

  final ReorderResultModel result;

  @override
  Widget build(BuildContext context) {
    return Phase8Scaffold(
      title: 'Added to Cart',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.successBannerBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${result.addedCount} items added to your cart. Your cart is ready to review.',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.actionPrimary,
                ),
              ),
            ),
            if (result.skippedCount > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8DB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${result.skippedCount} item(s) were skipped because they are unavailable.',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brandOliveHeading,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  _RowStat('Items added', '${result.addedCount}'),
                  const SizedBox(height: 8),
                  _RowStat('Skipped', '${result.skippedCount}'),
                  if (result.subtotal != null) ...[
                    const SizedBox(height: 8),
                    _RowStat(
                      'Cart subtotal',
                      '\$${result.subtotal!.toStringAsFixed(2)}',
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => context.go('/cart'),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Go to Cart',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () => context.go('/home'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Keep shopping',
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

class _RowStat extends StatelessWidget {
  const _RowStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.labelVibrantSecondary,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.labelPrimary,
          ),
        ),
      ],
    );
  }
}
