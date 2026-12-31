import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../phase5/data/models/phase5_models.dart';
import '../../../phase7/presentation/providers/cart_controller.dart';
import '../../../phase9/presentation/providers/phase9_providers.dart';
import '../../data/models/catalog_models.dart';
import '../providers/catalog_providers.dart';
import 'conditional_product_info_screen.dart';

/// Product Detail bottom sheet strictly matching Figma `5:12143`.
/// Displays `bin_location` when returned by backend (resolving G9) and omits
/// absent optional fields (`rating`, `description`, etc.).
class ProductDetailSheet extends ConsumerWidget {
  const ProductDetailSheet({super.key, required this.item});

  final ProductItemModel item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = item.isMenuItem
        ? AsyncValue.data(item)
        : ref.watch(productDetailProvider(item.id));
    final current = detailAsync.asData?.value ?? item;
    final favType = current.isMenuItem ? 'menu_item' : 'product';
    ref.watch(favoritesControllerProvider);
    final isSaved = ref
        .read(favoritesControllerProvider.notifier)
        .isFavorited(favType, current.id);

    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Circular close X button above sheet (`5:12143`)
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                size: 20,
                color: AppColors.labelPrimary,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Rounded white detail sheet
          Flexible(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero image + badge + bookmark
                    AspectRatio(
                      aspectRatio: 1.25,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (current.primaryImage != null)
                            Image.network(
                              current.primaryImage!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: AppColors.fillVibrantTertiary,
                                child: const Icon(
                                  Icons.shopping_basket_outlined,
                                  size: 48,
                                  color: AppColors.gray2,
                                ),
                              ),
                            )
                          else
                            Container(
                              color: AppColors.fillVibrantTertiary,
                              child: const Icon(
                                Icons.shopping_basket_outlined,
                                size: 48,
                                color: AppColors.gray2,
                              ),
                            ),
                          if (current.onSale)
                            Positioned(
                              top: 14,
                              left: 14,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE53935),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                                child: const Text(
                                  'On sale',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: InkWell(
                              onTap: () async {
                                final isAuth = ref
                                    .read(authControllerProvider)
                                    .isAuthenticated;
                                if (!isAuth) {
                                  Navigator.of(context).pop();
                                  context.push('/welcome');
                                  return;
                                }
                                try {
                                  final saved = await ref
                                      .read(
                                        favoritesControllerProvider.notifier,
                                      )
                                      .toggle(
                                        itemType: favType,
                                        itemId: current.id,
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
                                        duration: const Duration(seconds: 3),
                                        persist: false,
                                        behavior: SnackBarBehavior.floating,
                                        content: Text(
                                          saved
                                              ? 'Saved to favorites'
                                              : 'Removed from favorites',
                                        ),
                                        action: saved
                                            ? SnackBarAction(
                                                label: 'View',
                                                textColor:
                                                    AppColors.tileAccentYellow,
                                                onPressed: () {
                                                  messenger
                                                      .hideCurrentSnackBar();
                                                  router.push('/favorites');
                                                },
                                              )
                                            : null,
                                      ),
                                    );
                                } on ApiException catch (e) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context)
                                    ..clearSnackBars()
                                    ..showSnackBar(
                                      SnackBar(
                                        duration: const Duration(seconds: 3),
                                        persist: false,
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor:
                                            AppColors.textDangerAccessible,
                                        content: Text(e.message),
                                      ),
                                    );
                                }
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isSaved
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  size: 20,
                                  color: isSaved
                                      ? const Color(0xFF4ADE80)
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Title
                            Text(
                              current.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.labelPrimary,
                              ),
                            ),
                            if (current.displaySubtitle.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                current.displaySubtitle,
                                style: AppTypography.bodySecondary,
                              ),
                            ],
                            if (current.binLocation != null &&
                                current.binLocation!.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.successBannerBg,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                                child: Text(
                                  'Aisle / Location: ${current.binLocation}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.actionPrimary,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),

                            // Price + Add button row (`5:12143`)
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '\$${current.price.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.labelPrimary,
                                        ),
                                      ),
                                      if (current.compareAtPrice != null &&
                                          current.compareAtPrice! >
                                              current.price)
                                        Text(
                                          '\$${current.compareAtPrice!.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color:
                                                AppColors.labelVibrantSecondary,
                                            decoration:
                                                TextDecoration.lineThrough,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  height: 46,
                                  child: ElevatedButton.icon(
                                    onPressed: current.isOrderable
                                        ? () async {
                                            if (current.isMenuItem) {
                                              Navigator.of(context).pop();
                                              context.push(
                                                '/kitchen/customize',
                                                extra: {
                                                  'item': KitchenMenuItemModel(
                                                    id: current.id,
                                                    name: current.name,
                                                    price: current.price,
                                                    description:
                                                        current.description,
                                                    categoryId:
                                                        current.categoryId,
                                                    categoryName:
                                                        current.categoryName,
                                                    image: current.primaryImage,
                                                    prepMinutesMin:
                                                        current.prepMinutesMin,
                                                    prepMinutesMax:
                                                        current.prepMinutesMax,
                                                    soldOut: current.soldOut,
                                                    orderable:
                                                        current.isOrderable,
                                                    taxable: current.taxable,
                                                  ),
                                                },
                                              );
                                              return;
                                            }
                                            final isAuth = ref
                                                .read(authControllerProvider)
                                                .isAuthenticated;
                                            if (!isAuth) {
                                              Navigator.of(context).pop();
                                              context.push('/welcome');
                                              return;
                                            }
                                            try {
                                              final storeId = await ref.read(
                                                effectiveStoreIdProvider.future,
                                              );
                                              if (storeId == null) return;
                                              await ref
                                                  .read(
                                                    cartControllerProvider
                                                        .notifier,
                                                  )
                                                  .addItem(
                                                    storeId: storeId,
                                                    productId: current.id,
                                                    quantity: 1,
                                                  );
                                              if (!context.mounted) return;
                                              final messenger =
                                                  ScaffoldMessenger.of(context);
                                              final router = GoRouter.of(
                                                context,
                                              );
                                              Navigator.of(context).pop();
                                              messenger
                                                ..clearSnackBars()
                                                ..showSnackBar(
                                                  SnackBar(
                                                    duration: const Duration(
                                                      seconds: 3,
                                                    ),
                                                    persist: false,
                                                    behavior: SnackBarBehavior
                                                        .floating,
                                                    content: Text(
                                                      'Added ${current.name} to cart.',
                                                    ),
                                                    action: SnackBarAction(
                                                      label: 'View cart',
                                                      textColor: AppColors
                                                          .tileAccentYellow,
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
                                                  backgroundColor: AppColors
                                                      .textDangerAccessible,
                                                ),
                                              );
                                            }
                                          }
                                        : null,
                                    style: ElevatedButton.styleFrom(
                                      elevation: 0,
                                      backgroundColor: AppColors.actionPrimary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.pill,
                                        ),
                                      ),
                                    ),
                                    icon: Icon(
                                      current.isMenuItem
                                          ? Icons.tune
                                          : Icons.add,
                                      size: 18,
                                    ),
                                    label: Text(
                                      current.isOrderable
                                          ? (current.isMenuItem
                                                ? 'Customize'
                                                : 'Add')
                                          : 'Sold out',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            if (current.hasRating) ...[
                              const SizedBox(height: 12),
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
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${current.rating!.average!.toStringAsFixed(1)} (${current.rating!.count})',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            if (current.brand != null ||
                                current.dietary.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (current.brand != null)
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
                                        current.brand!,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.labelPrimary,
                                        ),
                                      ),
                                    ),
                                  for (final tag in current.dietary)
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
                                ],
                              ),
                            ],

                            if (current.description != null &&
                                current.description!.trim().isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(
                                current.description!.trim(),
                                style: AppTypography.bodySecondary,
                              ),
                            ],
                            const SizedBox(height: 16),
                            InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                Navigator.of(context).pop();
                                context.push(
                                  '/product-info',
                                  extra: ConditionalProductInfoArgs(
                                    item: current,
                                    mode: current.isMenuItem
                                        ? ProductInfoMode.preparedFood
                                        : ProductInfoMode.packagedReplacement,
                                  ),
                                );
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceWhite,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      size: 18,
                                      color: AppColors.actionPrimary,
                                    ),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Dietary & allergen information',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.labelPrimary,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 20,
                                      color: AppColors.labelVibrantSecondary,
                                    ),
                                  ],
                                ),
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
        ],
      ),
    );
  }
}
