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
import '../../phase8/presentation/order_detail_screens.dart';
import '../data/models/phase9_models.dart';
import '../data/phase9_repository.dart';
import 'providers/phase9_providers.dart';

/// Favorites / Saved Items screen matching Figma `396:29985`.
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  bool _bulkBusy = false;

  void _showToast(String msg, {VoidCallback? onUndo, bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          persist: false,
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? AppColors.textDangerAccessible : null,
          content: Text(msg),
          action: onUndo != null
              ? SnackBarAction(
                  label: 'Undo',
                  textColor: AppColors.tileAccentYellow,
                  onPressed: () {
                    messenger.hideCurrentSnackBar();
                    onUndo();
                  },
                )
              : null,
        ),
      );
  }

  Future<void> _addSingleToCart(FavoriteItemModel item) async {
    try {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null) return;
      await ref
          .read(cartControllerProvider.notifier)
          .addItem(
            storeId: storeId,
            productId: item.itemType == 'product' ? item.itemId : null,
            menuItemId: item.itemType == 'menu_item' ? item.itemId : null,
            quantity: 1,
          );
      if (!mounted) return;
      _showToast('Added ${item.name} to cart.');
    } on ApiException catch (e) {
      if (!mounted) return;
      _showToast(e.message, isError: true);
    }
  }

  Future<void> _addAllAvailable(List<FavoriteItemModel> items) async {
    final availableIds = items
        .where((i) => i.isAvailable)
        .map((i) => i.itemId)
        .toList();
    if (availableIds.isEmpty) return;
    setState(() => _bulkBusy = true);
    try {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null) return;
      final res = await ref
          .read(phase9RepositoryProvider)
          .addFavoritesToCart(storeId: storeId, itemIds: availableIds);
      await ref.read(cartControllerProvider.notifier).refresh();
      if (!mounted) return;
      _showToast(
        res.skippedCount > 0
            ? '${res.addedCount} added, ${res.skippedCount} skipped.'
            : '${res.addedCount} products added to cart.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      _showToast(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _bulkBusy = false);
    }
  }

  Future<void> _removeWithUndo(FavoriteItemModel item) async {
    try {
      await ref
          .read(favoritesControllerProvider.notifier)
          .toggle(itemType: item.itemType, itemId: item.itemId);
      if (!mounted) return;
      _showToast(
        '${item.name} removed from favorites',
        onUndo: () async {
          await ref
              .read(favoritesControllerProvider.notifier)
              .toggle(itemType: item.itemType, itemId: item.itemId);
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      _showToast(e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuth = ref.watch(authControllerProvider).isAuthenticated;
    final favsAsync = ref.watch(favoritesControllerProvider);

    return Phase8Scaffold(
      title: 'Favorites',
      body: !isAuth
          ? _CenteredEmpty(
              title: 'Sign in to view favorites',
              subtitle: 'Save products with the heart icon to find them here.',
              buttonLabel: 'Sign in',
              onTap: () => context.go('/welcome'),
            )
          : favsAsync.when(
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
              data: (items) {
                if (items.isEmpty) {
                  return _CenteredEmpty(
                    title: 'No favorites yet',
                    subtitle:
                        'Save products with the heart to find them here later.',
                    buttonLabel: 'Browse products',
                    onTap: () => context.go('/home'),
                  );
                }
                return Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.actionPrimary,
                        onRefresh: () => ref
                            .read(favoritesControllerProvider.notifier)
                            .refresh(),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                          children: [
                            Text(
                              '${items.length} saved products \u00B7 Prices and availability at your selected store.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.labelVibrantSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            for (final item in items) ...[
                              _FavoriteCard(
                                item: item,
                                onToggleHeart: () => _removeWithUndo(item),
                                onPrimaryTap: item.isAvailable
                                    ? () => _addSingleToCart(item)
                                    : () => context.push(
                                        '/stock-alerts/new',
                                        extra: {
                                          'productId': item.itemId,
                                          'name': item.name,
                                          'image': item.image,
                                        },
                                      ),
                              ),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                        child: SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _bulkBusy
                                ? null
                                : () => _addAllAvailable(items),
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
                              _bulkBusy
                                  ? 'Adding...'
                                  : 'Add all available items',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    required this.item,
    required this.onToggleHeart,
    required this.onPrimaryTap,
  });

  final FavoriteItemModel item;
  final VoidCallback onToggleHeart;
  final VoidCallback onPrimaryTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: item.image != null && item.image!.isNotEmpty
                      ? Image.network(
                          item.image!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _thumb(),
                        )
                      : _thumb(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    if (!item.isAvailable)
                      const Text(
                        'Sold out',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFC62828),
                        ),
                      )
                    else if (item.price != null)
                      Text(
                        '\$${item.price!.toStringAsFixed(2)}'
                        '${item.priceChanged ? ' (was \$${item.previousPrice!.toStringAsFixed(2)})' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleHeart,
                icon: const Icon(Icons.favorite, color: AppColors.actionPrimary),
              ),
            ],
          ),
          if (!item.isAvailable) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFDECEC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Unavailable today',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFC62828),
                ),
              ),
            ),
          ] else if (item.priceChanged) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8DB),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Price changed since you saved this item',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandOliveHeading,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: onPrimaryTap,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: AppColors.actionPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              child: Text(
                item.isAvailable ? 'Add to cart' : 'Notify me',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumb() {
    return Container(
      color: AppColors.fillVibrantTertiary,
      child: const Icon(
        Icons.shopping_basket_outlined,
        size: 22,
        color: AppColors.gray2,
      ),
    );
  }
}

class _CenteredEmpty extends StatelessWidget {
  const _CenteredEmpty({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.sheetHeading,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTypography.bodySecondary,
            ),
            const SizedBox(height: 20),
            SizedBox(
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
                  buttonLabel,
                  style: const TextStyle(
                    fontSize: 15,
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
