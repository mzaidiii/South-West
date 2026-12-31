import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../phase7/presentation/providers/cart_controller.dart';
import '../../stores/presentation/providers/stores_providers.dart';
import '../data/models/phase6_models.dart';
import 'providers/phase6_providers.dart';

/// Weekly Specials landing & category-filtered list matching Figma `411:27129`.
/// Live Railway currently returns `[]` on `GET /weekly-specials`.
class WeeklySpecialsScreen extends ConsumerStatefulWidget {
  const WeeklySpecialsScreen({super.key});

  @override
  ConsumerState<WeeklySpecialsScreen> createState() =>
      _WeeklySpecialsScreenState();
}

class _WeeklySpecialsScreenState extends ConsumerState<WeeklySpecialsScreen> {
  String _selectedCategory = 'All';

  @override
  Widget build(BuildContext context) {
    final specialsAsync = ref.watch(weeklySpecialsProvider);
    final selectedStore = ref.watch(selectedStoreProvider);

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(
                        Icons.chevron_left,
                        size: 28,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Weekly specials',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              // Store header bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Shopping from',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.labelSecondary,
                            ),
                          ),
                          Text(
                            selectedStore?.name ?? 'Selected store',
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
                    GestureDetector(
                      onTap: () => context.push('/stores'),
                      child: const Text(
                        'Change Store',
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
              const SizedBox(height: 8),

              Expanded(
                child: specialsAsync.when(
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
                          'Could not load weekly specials',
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
                          onPressed: () =>
                              ref.invalidate(weeklySpecialsProvider),
                          child: const Text(
                            'Retry',
                            style: TextStyle(color: AppColors.actionPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  data: (specials) {
                    if (specials.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.campaign_outlined,
                                size: 46,
                                color: AppColors.gray2,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'No weekly specials right now',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Offers and stock are specific to your selected store.',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySecondary,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final categories = <String>{'All'};
                    for (final s in specials) {
                      if (s.categoryName != null &&
                          s.categoryName!.trim().isNotEmpty) {
                        categories.add(s.categoryName!.trim());
                      }
                    }
                    final filtered = _selectedCategory == 'All'
                        ? specials
                        : specials
                              .where(
                                (s) =>
                                    s.categoryName?.trim() == _selectedCategory,
                              )
                              .toList();

                    return RefreshIndicator(
                      color: AppColors.actionPrimary,
                      onRefresh: () async {
                        ref.invalidate(weeklySpecialsProvider);
                        await ref.read(weeklySpecialsProvider.future);
                      },
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        children: [
                          const Text(
                            "This week's fresh finds",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (categories.length > 1) ...[
                            SizedBox(
                              height: 38,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  for (final cat in categories) ...[
                                    GestureDetector(
                                      onTap: () => setState(
                                        () => _selectedCategory = cat,
                                      ),
                                      child: Container(
                                        margin: const EdgeInsets.only(right: 8),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _selectedCategory == cat
                                              ? AppColors.actionPrimary
                                              : AppColors.surfaceWhite,
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.pill,
                                          ),
                                          border: Border.all(
                                            color: _selectedCategory == cat
                                                ? AppColors.actionPrimary
                                                : AppColors.cardBorder,
                                          ),
                                        ),
                                        child: Text(
                                          cat,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: _selectedCategory == cat
                                                ? Colors.white
                                                : AppColors.labelPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          for (final item in filtered) ...[
                            _SpecialCard(
                              item: item,
                              onTap: () => context.push(
                                '/weekly-specials/detail',
                                extra: item,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 6),
                          const Text(
                            'Offers and stock are specific to your selected store.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.labelVibrantSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Special Detail screen matching Figma `411:27129` (active + expired states).
class SpecialDetailScreen extends ConsumerWidget {
  const SpecialDetailScreen({super.key, required this.item});

  final WeeklySpecialModel item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeName =
        ref.watch(selectedStoreProvider)?.name ?? 'your selected store';
    final savings = item.savingsAmount;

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
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(
                        Icons.chevron_left,
                        size: 28,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Special details',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    if (item.isExpired) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8DB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF2DF8A)),
                        ),
                        child: const Text(
                          'This weekly special has ended. Nothing is added at an expired deal price.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brandOliveHeading,
                          ),
                        ),
                      ),
                    ],
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 1.5,
                        child: item.image != null && item.image!.isNotEmpty
                            ? Image.network(
                                item.image!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _placeholder(),
                              )
                            : _placeholder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (item.sizeLabel != null) item.sizeLabel!,
                        '\$${(item.isExpired ? (item.regularPrice ?? item.specialPrice) : item.specialPrice).toStringAsFixed(2)}',
                      ].join(' \u00B7 '),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondaryAccessible,
                      ),
                    ),
                    if (!item.isExpired && savings != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.successBannerBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Save \$${savings.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.actionPrimary,
                              ),
                            ),
                            if (item.regularPrice != null)
                              Text(
                                'Regular price \$${item.regularPrice!.toStringAsFixed(2)}'
                                '${item.dateLabel != null ? ' \u00B7 ${item.dateLabel}' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.actionPrimary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Available at $storeName',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.terms?.isNotEmpty == true
                                ? item.terms!
                                : 'Price applies during the deal dates while stock lasts. No coupon required. Offer rechecked at checkout.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.labelVibrantSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: item.isExpired
                            ? () => context.pop()
                            : (item.soldOut || !item.available
                                  ? () => context.push(
                                      '/stock-alerts/new',
                                      extra: {
                                        'productId': item.productId ?? item.id,
                                        'name': item.name,
                                        'image': item.image,
                                      },
                                    )
                                  : () async {
                                      final isAuth = ref
                                          .read(authControllerProvider)
                                          .isAuthenticated;
                                      if (!isAuth) {
                                        context.push('/welcome');
                                        return;
                                      }
                                      if (item.productId == null) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'This special is missing a product_id.',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      try {
                                        final storeId = await ref.read(
                                          effectiveStoreIdProvider.future,
                                        );
                                        if (storeId == null) return;
                                        await ref
                                            .read(
                                              cartControllerProvider.notifier,
                                            )
                                            .addItem(
                                              storeId: storeId,
                                              productId: item.productId,
                                              quantity: 1,
                                            );
                                        if (!context.mounted) return;
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        final router = GoRouter.of(context);
                                        messenger
                                          ..clearSnackBars()
                                          ..showSnackBar(
                                            SnackBar(
                                              duration: const Duration(
                                                seconds: 3,
                                              ),
                                              persist: false,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              content: Text(
                                                'Added ${item.name} to cart.',
                                              ),
                                              action: SnackBarAction(
                                                label: 'View cart',
                                                textColor:
                                                    AppColors.tileAccentYellow,
                                                onPressed: () {
                                                  messenger
                                                      .hideCurrentSnackBar();
                                                  router.push('/cart');
                                                },
                                              ),
                                            ),
                                          );
                                      } on ApiException catch (e) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(e.message),
                                            backgroundColor:
                                                AppColors.textDangerAccessible,
                                          ),
                                        );
                                      }
                                    }),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColors.actionPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: Text(
                          item.isExpired
                              ? 'View current weekly ad'
                              : (item.soldOut || !item.available
                                    ? 'Notify me'
                                    : 'Add to cart \u2022 \$${item.specialPrice.toStringAsFixed(2)}'),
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
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.fillVibrantTertiary,
      child: const Center(
        child: Icon(Icons.local_offer_outlined, size: 42, color: AppColors.gray2),
      ),
    );
  }
}

class _SpecialCard extends StatelessWidget {
  const _SpecialCard({required this.item, required this.onTap});

  final WeeklySpecialModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final savings = item.savingsAmount;
    final soldOut = item.soldOut || !item.available;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 60,
                    height: 60,
                    child: item.image != null && item.image!.isNotEmpty
                        ? Image.network(
                            item.image!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: AppColors.fillVibrantTertiary,
                              child: const Icon(
                                Icons.local_offer_outlined,
                                color: AppColors.gray2,
                              ),
                            ),
                          )
                        : Container(
                            color: AppColors.fillVibrantTertiary,
                            child: const Icon(
                              Icons.local_offer_outlined,
                              color: AppColors.gray2,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (item.sizeLabel != null) item.sizeLabel!,
                          if (item.regularPrice != null)
                            'Was \$${item.regularPrice!.toStringAsFixed(2)}',
                          if (savings != null)
                            'Save \$${savings.toStringAsFixed(2)}',
                        ].join(' \u00B7 '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        soldOut
                            ? 'Sold out'
                            : '\$${item.specialPrice.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: soldOut
                              ? const Color(0xFFC62828)
                              : AppColors.labelPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (soldOut) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Unavailable at this store',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFC62828),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 40,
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
                  soldOut ? 'Notify me' : 'View special',
                  style: const TextStyle(
                    fontSize: 13,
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
