import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../data/models/phase8_models.dart';
import '../data/phase8_repository.dart';
import 'order_detail_screens.dart';
import 'providers/orders_providers.dart';

/// Substitution approval screen matching Figma `396:29991`:
/// - Proposed replacement (`Accept replacement` / `Refund this item`)
/// - `Response saved` confirmation
/// - `Response window ended` state
class SubstitutionReviewScreen extends ConsumerStatefulWidget {
  const SubstitutionReviewScreen({
    super.key,
    required this.orderId,
    required this.itemId,
    this.item,
  });

  final int orderId;
  final int itemId;
  final OrderItemModel? item;

  @override
  ConsumerState<SubstitutionReviewScreen> createState() =>
      _SubstitutionReviewScreenState();
}

class _SubstitutionReviewScreenState
    extends ConsumerState<SubstitutionReviewScreen> {
  bool _busy = false;
  bool? _accepted; // null => pending, true => accepted, false => refunded

  Future<void> _respond(bool accept) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(phase8RepositoryProvider)
          .respondToSubstitution(
            orderId: widget.orderId,
            itemId: widget.itemId,
            accept: accept,
          );
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(activeOrdersProvider);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _accepted = accept;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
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
    final item = widget.item;
    final expired = item?.substitutionStatus == 'expired';

    if (_accepted != null) {
      return Phase8Scaffold(
        title: 'Response saved',
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 28),
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.successBannerBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 32,
                    color: AppColors.actionPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _accepted! ? 'Replacement accepted' : 'Item marked for refund',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _accepted!
                    ? 'Your choice was sent to the store.'
                    : 'No replacement was added. Totals and any refund will update automatically.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySecondary,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () =>
                      context.go('/orders/${widget.orderId}/status'),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.actionPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'View updated order',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (expired) {
      return Phase8Scaffold(
        title: 'Item substitution',
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8DB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Response window ended \u2014 no replacement was added.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandOliveHeading,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your other items are unchanged.',
                style: AppTypography.bodySecondary,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () =>
                      context.go('/orders/${widget.orderId}/status'),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.actionPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'View order status',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Phase8Scaffold(
      title: 'Item substitution',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8DB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Action required',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandOliveHeading,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${item?.name ?? 'Item'} is unavailable',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.labelPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'We found a close replacement for an item in your order. Review it below.',
              style: AppTypography.bodySecondary,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item?.substituteName ?? 'Proposed replacement',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.labelPrimary,
                    ),
                  ),
                  if (item?.substitutePrice != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Proposed replacement \u2022 \$${item!.substitutePrice!.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.labelVibrantSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _busy ? null : () => _respond(true),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Accept replacement',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: _busy ? null : () => _respond(false),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.textDangerAccessible),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Refund this item',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDangerAccessible,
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
