import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../data/models/phase5_models.dart';
import 'providers/phase5_providers.dart';

/// Fresh Kitchen menu & availability screen matching Figma `251:4256`
/// (`Kitchen Availability States`). Uses live `GET /kitchen-menu` &
/// `GET /kitchen-menu/categories` data.
class KitchenMenuScreen extends ConsumerStatefulWidget {
  const KitchenMenuScreen({super.key});

  @override
  ConsumerState<KitchenMenuScreen> createState() => _KitchenMenuScreenState();
}

class _KitchenMenuScreenState extends ConsumerState<KitchenMenuScreen> {
  int? _selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    final menuAsync = ref.watch(kitchenMenuProvider);
    final categoriesAsync = ref.watch(kitchenCategoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  _CircleBackButton(onTap: () => context.pop()),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Fresh Kitchen',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Category tabs
            categoriesAsync.maybeWhen(
              data: (cats) => cats.isEmpty
                  ? const SizedBox.shrink()
                  : SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          _CategoryPill(
                            label: 'All',
                            selected: _selectedCategoryId == null,
                            onTap: () =>
                                setState(() => _selectedCategoryId = null),
                          ),
                          for (final cat in cats) ...[
                            const SizedBox(width: 8),
                            _CategoryPill(
                              label: cat.name,
                              selected: _selectedCategoryId == cat.id,
                              onTap: () =>
                                  setState(() => _selectedCategoryId = cat.id),
                            ),
                          ],
                        ],
                      ),
                    ),
              orElse: () => const SizedBox.shrink(),
            ),

            Expanded(
              child: menuAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.actionPrimary,
                  ),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Could not load kitchen menu',
                        style: AppTypography.compactTitle.copyWith(
                          color: AppColors.textDangerAccessible,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        err.toString(),
                        textAlign: TextAlign.center,
                        style: AppTypography.errorCaption,
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => ref.invalidate(kitchenMenuProvider),
                        child: const Text(
                          'Retry',
                          style: TextStyle(color: AppColors.actionPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                data: (menu) {
                  final items = _selectedCategoryId == null
                      ? menu.items
                      : menu.items
                            .where((i) => i.categoryId == _selectedCategoryId)
                            .toList();

                  if (items.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'No kitchen items available right now.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySecondary,
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.actionPrimary,
                    onRefresh: () async {
                      ref.invalidate(kitchenMenuProvider);
                      ref.invalidate(kitchenCategoriesProvider);
                      await ref.read(kitchenMenuProvider.future);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _KitchenAvailabilityCard(
                          item: item,
                          kitchenOpen: menu.kitchenOpen,
                          kitchenOpensAt: menu.kitchenOpensAt,
                          kitchenClosesAt: menu.kitchenClosesAt,
                          onCustomize: () => context.push(
                            '/kitchen/customize',
                            extra: {
                              'item': item,
                              'globalProteins': menu.globalProteinOptions,
                            },
                          ),
                        );
                      },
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

class _KitchenAvailabilityCard extends StatelessWidget {
  const _KitchenAvailabilityCard({
    required this.item,
    required this.kitchenOpen,
    this.kitchenOpensAt,
    this.kitchenClosesAt,
    required this.onCustomize,
  });

  final KitchenMenuItemModel item;
  final bool kitchenOpen;
  final String? kitchenOpensAt;
  final String? kitchenClosesAt;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context) {
    final bool isSoldOut = item.soldOut || (!item.orderable && kitchenOpen);
    final bool isClosed = !kitchenOpen;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: (!isSoldOut && !isClosed) ? onCustomize : null,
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: item.image != null && item.image!.isNotEmpty
                        ? Image.network(
                            item.image!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _thumbPlaceholder(),
                          )
                        : _thumbPlaceholder(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.labelPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _AvailabilityBadge(
                            isSoldOut: isSoldOut,
                            isClosed: isClosed,
                            kitchenClosesAt: kitchenClosesAt,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${item.price.toStringAsFixed(2)}'
                        '${item.categoryName != null ? ' \u00B7 ${item.categoryName}' : ''}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondaryAccessible,
                        ),
                      ),
                      if (item.description != null &&
                          item.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.description!.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.labelVibrantSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            if (item.prepTimeLabel != null && !isSoldOut && !isClosed) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F2F7),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule,
                      size: 13,
                      color: AppColors.textSecondaryAccessible,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.prepTimeLabel!,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondaryAccessible,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (isClosed) ...[
              const SizedBox(height: 8),
              Text(
                kitchenOpensAt != null
                    ? 'The kitchen is currently closed. Opens at $kitchenOpensAt.'
                    : 'The kitchen is currently closed.',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.labelVibrantSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          context.push('/notifications/preferences'),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.cardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      ),
                      child: const Text(
                        'Notify me',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (isSoldOut) ...[
              const SizedBox(height: 8),
              const Text(
                'This kitchen item sold out for today. Check back tomorrow.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.labelVibrantSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _thumbPlaceholder() {
    return Container(
      color: const Color(0xFFF5DFC3),
      child: const Icon(
        Icons.restaurant_outlined,
        size: 24,
        color: AppColors.brandOliveHeading,
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge({
    required this.isSoldOut,
    required this.isClosed,
    this.kitchenClosesAt,
  });

  final bool isSoldOut;
  final bool isClosed;
  final String? kitchenClosesAt;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final String label;

    if (isClosed) {
      bg = const Color(0xFFFDECEC);
      fg = const Color(0xFFC62828);
      label = 'Kitchen closed';
    } else if (isSoldOut) {
      bg = const Color(0xFFFFF1E6);
      fg = const Color(0xFFB45309);
      label = 'Sold out today';
    } else {
      bg = const Color(0xFFE6F4EA);
      fg = AppColors.actionPrimary;
      label = kitchenClosesAt != null
          ? 'Until $kitchenClosesAt'
          : 'Available';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.actionPrimary : AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: selected ? AppColors.actionPrimary : AppColors.cardBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.labelPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleBackButton extends StatelessWidget {
  const _CircleBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          color: Color(0xFFF2F2F7),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.arrow_back,
          size: 18,
          color: AppColors.labelPrimary,
        ),
      ),
    );
  }
}
