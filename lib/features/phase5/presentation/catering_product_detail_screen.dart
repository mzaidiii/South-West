import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../phase7/presentation/providers/cart_controller.dart';
import '../data/models/phase5_models.dart';

/// Catering Product Detail screen matching Figma `261:4358`
/// (`Catering - Product Detail`).
///
/// Displays all live `GET /catering/products` fields (`description`,
/// `category`, `images[]`, `serving_sizes[]`, `min_order_quantity`,
/// `customizable`/`option_groups[]`, `dietary[]`, `compare_at_price`, and
/// `rating` when `count > 0`). Per-item `special_instructions` awaits
/// backend checkout confirmation (**Q3**).
class CateringProductDetailScreen extends ConsumerStatefulWidget {
  const CateringProductDetailScreen({super.key, required this.item});

  final CateringProductModel item;

  @override
  ConsumerState<CateringProductDetailScreen> createState() =>
      _CateringProductDetailScreenState();
}

class _CateringProductDetailScreenState
    extends ConsumerState<CateringProductDetailScreen> {
  String _mode = 'delivery';
  late int _quantity;
  int _selectedSizeIndex = 0;
  int _currentImageIndex = 0;
  CateringScheduleSelection? _schedule;
  final TextEditingController _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _quantity = widget.item.minOrderQuantity < 1
        ? 1
        : widget.item.minOrderQuantity;
  }

  double get _activeUnitPrice {
    final sizes = widget.item.servingSizes;
    if (sizes.isNotEmpty && _selectedSizeIndex < sizes.length) {
      return sizes[_selectedSizeIndex].price;
    }
    return widget.item.price;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  Future<void> _pickSchedule() async {
    final result = await context.push<CateringScheduleSelection>(
      '/catering/schedule',
      extra: widget.item.advanceNoticeDays,
    );
    if (result != null && mounted) {
      setState(() => _schedule = result);
    }
  }

  Future<void> _continueToReview() async {
    if (_schedule == null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            content: Text('Please select a date & time slot first.'),
            backgroundColor: AppColors.textDangerAccessible,
          ),
        );
      return;
    }
    final isAuth = ref.read(authControllerProvider).isAuthenticated;
    if (!isAuth) {
      context.push('/welcome');
      return;
    }
    try {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null) return;
      await ref
          .read(cartControllerProvider.notifier)
          .addItem(
            storeId: storeId,
            menuItemId: widget.item.id,
            quantity: _quantity.toDouble(),
          );
      final scheduledIso =
          '${_schedule!.date.toIso8601String().split('T').first}T${_schedule!.slotStart}';
      final draft = ref.read(checkoutDraftProvider);
      ref
          .read(checkoutDraftProvider.notifier)
          .update(
            draft.copyWith(fulfillment: _mode, scheduledFor: scheduledIso),
          );
      if (!mounted) return;
      context.push('/checkout/delivery');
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

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final noticeDays = item.advanceNoticeDays;
    final serves = item.servesLabel;

    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Yellow top strip
            Container(
              height: MediaQuery.of(context).padding.top + 8,
              color: AppColors.brandYellowBg,
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Hero image gallery with back button
                  AspectRatio(
                    aspectRatio: 1.45,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (item.images.isNotEmpty)
                          PageView.builder(
                            itemCount: item.images.length,
                            onPageChanged: (i) =>
                                setState(() => _currentImageIndex = i),
                            itemBuilder: (_, i) => Image.network(
                              item.images[i],
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _placeholder(),
                            ),
                          )
                        else
                          _placeholder(),
                        if (item.images.length > 1)
                          Positioned(
                            bottom: 10,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                item.images.length,
                                (i) => Container(
                                  width: i == _currentImageIndex ? 16 : 6,
                                  height: 6,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i == _currentImageIndex
                                        ? Colors.white
                                        : Colors.white54,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 12,
                          left: 12,
                          child: InkWell(
                            onTap: () => context.pop(),
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.chevron_left,
                                size: 22,
                                color: AppColors.labelPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.category != null ||
                            item.customizable ||
                            item.dietary.isNotEmpty ||
                            item.hasRating) ...[
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (item.category != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.fillVibrantTertiary,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: Text(
                                    item.category!,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.labelPrimary,
                                    ),
                                  ),
                                ),
                              if (item.customizable)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.successBannerBg,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: const Text(
                                    'Customizable',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.actionPrimary,
                                    ),
                                  ),
                                ),
                              for (final tag in item.dietary)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.successBannerBg,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: Text(
                                    tag,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.actionPrimary,
                                    ),
                                  ),
                                ),
                              if (item.hasRating)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.actionPrimary,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        size: 11,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        '${item.rating!.average!.toStringAsFixed(1)} (${item.rating!.count})',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              '\$${_activeUnitPrice.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppColors.labelPrimary,
                              ),
                            ),
                            if (item.compareAtPrice != null &&
                                item.compareAtPrice! > _activeUnitPrice) ...[
                              const SizedBox(width: 8),
                              Text(
                                '\$${item.compareAtPrice!.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.labelVibrantSecondary,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            ],
                            if (serves != null) ...[
                              const SizedBox(width: 10),
                              Text(
                                serves,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.labelVibrantSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (item.description != null &&
                            item.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            item.description!.trim(),
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: AppColors.labelVibrantSecondary,
                            ),
                          ),
                        ],

                        if (item.servingSizes.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const Text(
                            'Serving size',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(
                              item.servingSizes.length,
                              (i) {
                                final sz = item.servingSizes[i];
                                final selected = i == _selectedSizeIndex;
                                final sub = sz.displaySubtitle;
                                return ChoiceChip(
                                  selected: selected,
                                  onSelected: (_) =>
                                      setState(() => _selectedSizeIndex = i),
                                  selectedColor: AppColors.successBannerBg,
                                  backgroundColor: AppColors.surfaceWhite,
                                  side: BorderSide(
                                    color: selected
                                        ? AppColors.actionPrimary
                                        : AppColors.cardBorder,
                                  ),
                                  label: Text(
                                    sub.isNotEmpty
                                        ? '${sz.label} \u00B7 $sub \u00B7 \$${sz.price.toStringAsFixed(2)}'
                                        : '${sz.label} \u00B7 \$${sz.price.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? AppColors.actionPrimary
                                          : AppColors.labelPrimary,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],

                        if (item.optionGroups.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          for (final group in item.optionGroups) ...[
                            Text(
                              group.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.labelPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              group.options
                                  .map(
                                    (o) => o.priceDelta > 0
                                        ? '${o.name} (+\$${o.priceDelta.toStringAsFixed(2)})'
                                        : o.name,
                                  )
                                  .join(', '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.labelVibrantSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],

                        const SizedBox(height: 18),
                        const Text(
                          'Delivery or pickup',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F2F7),
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _SegmentButton(
                                  label: 'Delivery',
                                  selected: _mode == 'delivery',
                                  onTap: () =>
                                      setState(() => _mode = 'delivery'),
                                ),
                              ),
                              Expanded(
                                child: _SegmentButton(
                                  label: 'Pickup',
                                  selected: _mode == 'pickup',
                                  onTap: () =>
                                      setState(() => _mode = 'pickup'),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Quantity',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.actionPrimary,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _QtyButton(
                                    icon: Icons.remove,
                                    onTap: _quantity > item.minOrderQuantity
                                        ? () => setState(() => _quantity--)
                                        : null,
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    child: Text(
                                      '$_quantity',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  _QtyButton(
                                    icon: Icons.add,
                                    onTap: () => setState(() => _quantity++),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),
                        Text(
                          _mode == 'delivery'
                              ? 'Delivery date & time'
                              : 'Pickup date & time',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _pickSchedule,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                  color: AppColors.actionPrimary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _schedule == null
                                        ? 'Select a date & time'
                                        : '${_formatDate(_schedule!.date)} \u00B7 ${_schedule!.slotStart}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: _schedule == null
                                          ? FontWeight.w500
                                          : FontWeight.w700,
                                      color: AppColors.labelPrimary,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  size: 20,
                                  color: AppColors.labelVibrantSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Catering orders require at least $noticeDays ${noticeDays == 1 ? 'day' : 'days'}' notice.",
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.labelVibrantSecondary,
                          ),
                        ),

                        const SizedBox(height: 18),
                        const Text(
                          'Special instructions',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F2F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            controller: _notesCtrl,
                            maxLines: 3,
                            minLines: 1,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.labelPrimary,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Dietary needs, setup requests...',
                              hintStyle: TextStyle(
                                fontSize: 14,
                                color: AppColors.labelVibrantSecondary,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _continueToReview,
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
                            child: Text(
                              'Continue to review \u2022 \$${(_activeUnitPrice * _quantity).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.fillVibrantTertiary,
      child: const Center(
        child: Icon(
          Icons.celebration_outlined,
          size: 48,
          color: AppColors.gray2,
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.actionPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.labelPrimary,
          ),
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(
          icon,
          size: 18,
          color: onTap == null ? Colors.white54 : Colors.white,
        ),
      ),
    );
  }
}
