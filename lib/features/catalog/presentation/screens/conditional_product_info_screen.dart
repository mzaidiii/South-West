import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../auth/presentation/widgets/auth_widgets.dart';
import '../../../phase7/presentation/providers/cart_controller.dart';
import '../../../phase9/presentation/providers/phase9_providers.dart';
import '../../../stores/presentation/providers/stores_providers.dart';
import '../../data/models/catalog_models.dart';
import '../providers/catalog_providers.dart';

enum ProductInfoMode { preparedFood, packagedReplacement }

/// Navigation payload for `/product-info`.
class ConditionalProductInfoArgs {
  const ConditionalProductInfoArgs({
    required this.item,
    required this.mode,
    this.replacingItemName,
  });

  final ProductItemModel item;
  final ProductInfoMode mode;
  final String? replacingItemName;
}

/// Conditional Product Information screens strictly matching Figma `396:29988`:
/// - `ProductInfoMode.preparedFood`: Fresh Kitchen prepared food view with dietary/allergy prompt.
/// - `ProductInfoMode.packagedReplacement`: Packaged item / substitute review view with label prompt.
class ConditionalProductInfoScreen extends ConsumerWidget {
  const ConditionalProductInfoScreen({super.key, required this.args});

  final ConditionalProductInfoArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStore = ref.watch(selectedStoreProvider);
    final storesAsync = ref.watch(storesListProvider);
    final store = selectedStore ?? storesAsync.asData?.value.firstOrNull;
    final storeName = store?.name ?? 'Choose a store';

    if (args.mode == ProductInfoMode.preparedFood) {
      return _PreparedFoodView(
        item: args.item,
        storeId: store?.id,
        storeName: storeName,
      );
    }

    return _PackagedReplacementView(
      item: args.item,
      storeId: store?.id,
      storeName: storeName,
      replacingItemName: args.replacingItemName,
    );
  }
}

class _PreparedFoodView extends ConsumerWidget {
  const _PreparedFoodView({
    required this.item,
    required this.storeId,
    required this.storeName,
  });

  final ProductItemModel item;
  final int? storeId;
  final String storeName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.36],
            colors: [AppColors.tileAccentYellow, AppColors.surfaceWhite],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _TopHeader(title: 'Fresh Kitchen', storeName: storeName),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: AspectRatio(
                          aspectRatio: 1.45,
                          child: item.primaryImage != null
                              ? Image.network(
                                  item.primaryImage!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: AppColors.tileAccentYellow,
                                    child: const Icon(
                                      Icons.restaurant_outlined,
                                      size: 48,
                                      color: AppColors.actionPrimary,
                                    ),
                                  ),
                                )
                              : Container(
                                  color: AppColors.tileAccentYellow,
                                  child: const Icon(
                                    Icons.restaurant_outlined,
                                    size: 48,
                                    color: AppColors.actionPrimary,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '\$${item.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Fresh Kitchen · $storeName',
                        style: AppTypography.bodySecondary,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Questions before you order?',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.labelPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Contact the store about dietary needs. Missing information does not mean this item is suitable for an allergy or dietary restriction.',
                              style: AppTypography.bodySecondary,
                            ),
                            const SizedBox(height: 14),
                            _ViewStoreDetailsButton(storeId: storeId),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () async {
                          final isAuth = ref
                              .read(authControllerProvider)
                              .isAuthenticated;
                          if (!isAuth) {
                            context.push('/welcome');
                            return;
                          }
                          final type = item.isMenuItem
                              ? 'menu_item'
                              : 'product';
                          try {
                            final saved = await ref
                                .read(favoritesControllerProvider.notifier)
                                .toggle(itemType: type, itemId: item.id);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context)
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
                        icon: Icon(
                          ref
                                  .watch(favoritesControllerProvider)
                                  .asData
                                  ?.value
                                  .any(
                                    (f) =>
                                        f.itemType ==
                                            (item.isMenuItem
                                                ? 'menu_item'
                                                : 'product') &&
                                        f.itemId == item.id,
                                  ) ==
                              true
                              ? Icons.favorite
                              : Icons.favorite_border,
                          size: 24,
                          color: AppColors.actionPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      AuthPrimaryButton(
                        label: item.isOrderable
                            ? 'Add to cart · \$${item.price.toStringAsFixed(2)}'
                            : 'Sold out',
                        onPressed: item.isOrderable
                            ? () async {
                                final isAuth = ref
                                    .read(authControllerProvider)
                                    .isAuthenticated;
                                if (!isAuth) {
                                  context.push('/welcome');
                                  return;
                                }
                                try {
                                  final storeId = await ref.read(
                                    effectiveStoreIdProvider.future,
                                  );
                                  if (storeId == null) return;
                                  await ref
                                      .read(cartControllerProvider.notifier)
                                      .addItem(
                                        storeId: storeId,
                                        productId: item.isMenuItem
                                            ? null
                                            : item.id,
                                        menuItemId: item.isMenuItem
                                            ? item.id
                                            : null,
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
                                        duration: const Duration(seconds: 3),
                                        persist: false,
                                        behavior: SnackBarBehavior.floating,
                                        content: Text(
                                          'Added ${item.name} to cart.',
                                        ),
                                        action: SnackBarAction(
                                          label: 'View cart',
                                          textColor: AppColors.tileAccentYellow,
                                          onPressed: () {
                                            messenger.hideCurrentSnackBar();
                                            router.push('/cart');
                                          },
                                        ),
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
                              }
                            : null,
                      ),
                    ],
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

class _PackagedReplacementView extends StatelessWidget {
  const _PackagedReplacementView({
    required this.item,
    required this.storeId,
    required this.storeName,
    this.replacingItemName,
  });

  final ProductItemModel item;
  final int? storeId;
  final String storeName;
  final String? replacingItemName;

  @override
  Widget build(BuildContext context) {
    final isReplacement =
        replacingItemName != null && replacingItemName!.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      body: SafeArea(
        child: Column(
          children: [
            _TopHeader(title: 'Product details', storeName: storeName),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: item.primaryImage != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      item.primaryImage!,
                                      width: 96,
                                      height: 96,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.inventory_2_outlined,
                                        size: 56,
                                        color: AppColors.actionPrimary,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.inventory_2_outlined,
                                    size: 56,
                                    color: AppColors.actionPrimary,
                                  ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isReplacement
                                ? 'Proposed replacement · \$${item.price.toStringAsFixed(2)}'
                                : '${item.displaySubtitle.isNotEmpty ? '${item.displaySubtitle} · ' : ''}\$${item.price.toStringAsFixed(2)}',
                            style: AppTypography.bodySecondary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Check the package before use card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Check the package before use',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'For dietary questions, contact the store and check the product label. Missing information does not mean this product is suitable for an allergy or dietary restriction.',
                            style: AppTypography.bodySecondary,
                          ),
                          const SizedBox(height: 14),
                          _ViewStoreDetailsButton(storeId: storeId),
                        ],
                      ),
                    ),
                    if (isReplacement) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Review before replacing $replacingItemName',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Nothing is added to your order until you accept a replacement.',
                        style: AppTypography.bodySecondary,
                      ),
                    ],
                    const SizedBox(height: 22),
                    AuthPrimaryButton(
                      label: isReplacement
                          ? 'Back to substitute review'
                          : 'Done',
                      onPressed: () => context.pop(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopHeader extends StatelessWidget {
  const _TopHeader({required this.title, required this.storeName});

  final String title;
  final String storeName;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.43,
                  color: AppColors.labelPrimary,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(
                    Icons.chevron_left,
                    size: 28,
                    color: AppColors.labelPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      storeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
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
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.actionPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ViewStoreDetailsButton extends StatelessWidget {
  const _ViewStoreDetailsButton({required this.storeId});

  final int? storeId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: OutlinedButton(
        onPressed: () {
          if (storeId != null && storeId! > 0) {
            context.push('/stores/$storeId');
          } else {
            context.push('/stores');
          }
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surfaceWhite,
          side: const BorderSide(color: AppColors.cardBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
        ),
        child: const Text(
          'View store details',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.actionPrimary,
          ),
        ),
      ),
    );
  }
}
