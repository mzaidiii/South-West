import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/widgets/auth_widgets.dart';
import '../../data/models/store_models.dart';
import '../providers/stores_providers.dart';

/// Store Selected confirmation screen strictly matching Figma `398:84370`.
class StoreSelectedScreen extends ConsumerWidget {
  const StoreSelectedScreen({super.key, required this.store});

  final StoreModel store;

  String _formatHours(Map<String, dynamic>? hours, String fallback) {
    if (hours == null || hours.isEmpty) return fallback;
    final open = hours['open'];
    final close = hours['close'];
    if (open != null && close != null) {
      return '$open\u2013$close';
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shortName = store.name.contains('\u2014')
        ? store.name.split('\u2014').last.trim()
        : store.name;
    final fullAddress = [store.address, store.formattedCityStateZip]
        .where((e) => e != null && e.isNotEmpty)
        .join(', ');
    final groceryHoursStr = _formatHours(
      store.groceryHours,
      store.opensAt != null && store.closesAt != null
          ? '${store.opensAt}\u2013${store.closesAt}'
          : '',
    );
    final kitchenHoursStr = _formatHours(store.kitchenHours, '');

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.54],
            colors: [AppColors.tileAccentYellow, AppColors.surfaceWhite],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Store selected',
                      style: TextStyle(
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Shopping from',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.labelSecondary,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => context.go('/stores'),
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
                    const SizedBox(height: 4),
                    Text(
                      store.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Soft green pin badge (`398:84370`)
                      Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          color: AppColors.successBannerBg,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: SvgPicture.asset(
                            AppAssets.iconStoreLocation,
                            width: 28,
                            height: 28,
                            colorFilter: const ColorFilter.mode(
                              AppColors.actionPrimary,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "You're shopping from $shortName",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 26 / 22,
                          letterSpacing: -0.26,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Products, prices, stock alerts and pickup times will use your selected store.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySecondary,
                      ),
                      const SizedBox(height: 24),

                      // Store summary card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(AppRadii.input),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(store.name, style: AppTypography.contactValue),
                            if (fullAddress.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                fullAddress,
                                style: AppTypography.bodySecondary,
                              ),
                            ],
                            if (groceryHoursStr.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Grocery & pickup \u00b7 $groceryHoursStr',
                                style: AppTypography.bodySecondary.copyWith(
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                            ],
                            if (kitchenHoursStr.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Fresh Kitchen \u00b7 $kitchenHoursStr',
                                style: AppTypography.bodySecondary.copyWith(
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Your cart is empty. Start shopping at this store.',
                          style: AppTypography.bodySecondary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      AuthPrimaryButton(
                        label: 'Browse groceries',
                        onPressed: () {
                          ref
                              .read(selectedStoreProvider.notifier)
                              .select(store);
                          context.go('/home');
                        },
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton(
                          onPressed: () {
                            ref
                                .read(selectedStoreProvider.notifier)
                                .select(store);
                            context.go('/home');
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surfaceWhite,
                            side: const BorderSide(
                              color: AppColors.buttonOutlineBorder,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                          ),
                          child: const Text(
                            'Browse Fresh Kitchen',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.43,
                              color: AppColors.actionPrimary,
                            ),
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
    );
  }
}
