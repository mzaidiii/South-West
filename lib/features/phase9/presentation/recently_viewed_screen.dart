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
import '../data/phase9_repository.dart';
import 'providers/phase9_providers.dart';

/// Recently Viewed / History screen matching Figma `422:8463`.
class RecentlyViewedScreen extends ConsumerWidget {
  const RecentlyViewedScreen({super.key});

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear viewed items?'),
        content: const Text(
          "This removes your recently viewed products from this device and account. This can't be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.textDangerAccessible,
              foregroundColor: Colors.white,
            ),
            child: const Text('Clear history'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(phase9RepositoryProvider).clearRecentlyViewed();
      ref.invalidate(recentlyViewedProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            content: Text('History cleared'),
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
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuth = ref.watch(authControllerProvider).isAuthenticated;
    final historyAsync = ref.watch(recentlyViewedProvider);

    return Phase8Scaffold(
      title: 'Viewed History',
      body: !isAuth
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Sign in to view history',
                      style: AppTypography.sheetHeading,
                    ),
                    const SizedBox(height: 16),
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
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: const Text('Sign in'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : historyAsync.when(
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
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: AppColors.successBannerBg,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.history,
                              size: 32,
                              color: AppColors.actionPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Nothing viewed yet',
                            style: AppTypography.sheetHeading,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Products you look at will show up here so you can find them again without searching.',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySecondary,
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () => context.go('/home'),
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
                              child: const Text('Start shopping'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return SafeArea(
                  top: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      for (final item in items) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceWhite,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: item.image != null &&
                                          item.image!.isNotEmpty
                                      ? Image.network(
                                          item.image!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Container(
                                            color: AppColors.fillVibrantTertiary,
                                          ),
                                        )
                                      : Container(
                                          color: AppColors.fillVibrantTertiary,
                                          child: const Icon(
                                            Icons.shopping_basket_outlined,
                                            size: 20,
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
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.labelPrimary,
                                      ),
                                    ),
                                    if (item.price != null)
                                      Text(
                                        '\$${item.price!.toStringAsFixed(2)}'
                                        '${item.previousPrice != null && item.previousPrice != item.price ? ' (was \$${item.previousPrice!.toStringAsFixed(2)})' : ''}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.labelVibrantSecondary,
                                        ),
                                      ),
                                    if (!item.isAvailable)
                                      const Text(
                                        'Unavailable',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFC62828),
                                        ),
                                      )
                                    else if (item.priceDropped)
                                      const Text(
                                        'Price dropped',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.actionPrimary,
                                        ),
                                      )
                                    else if (item.priceIncreased)
                                      const Text(
                                        'Price changed',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.brandOliveHeading,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (item.isAvailable)
                                ElevatedButton(
                                  onPressed: () async {
                                    try {
                                      final storeId = await ref.read(
                                        effectiveStoreIdProvider.future,
                                      );
                                      if (storeId == null) return;
                                      await ref
                                          .read(cartControllerProvider.notifier)
                                          .addItem(
                                            storeId: storeId,
                                            productId: item.itemId,
                                            quantity: 1,
                                          );
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                        ..clearSnackBars()
                                        ..showSnackBar(
                                          SnackBar(
                                            duration: const Duration(
                                              seconds: 3,
                                            ),
                                            persist: false,
                                            behavior: SnackBarBehavior.floating,
                                            content: Text(
                                              'Added ${item.name} to cart.',
                                            ),
                                          ),
                                        );
                                    } on ApiException catch (e) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                        ..clearSnackBars()
                                        ..showSnackBar(
                                          SnackBar(
                                            duration: const Duration(
                                              seconds: 3,
                                            ),
                                            persist: false,
                                            behavior: SnackBarBehavior.floating,
                                            backgroundColor:
                                                AppColors.textDangerAccessible,
                                            content: Text(e.message),
                                          ),
                                        );
                                    }
                                  },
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
                                    'Add',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                )
                              else
                                OutlinedButton(
                                  onPressed: () => context.push(
                                    '/stock-alerts/new',
                                    extra: {
                                      'productId': item.itemId,
                                      'name': item.name,
                                      'image': item.image,
                                    },
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: AppColors.actionPrimary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                    ),
                                  ),
                                  child: const Text(
                                    'Notify me',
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
                        const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton(
                          onPressed: () => _confirmClear(context, ref),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.cardBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Clear history',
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
                );
              },
            ),
    );
  }
}
