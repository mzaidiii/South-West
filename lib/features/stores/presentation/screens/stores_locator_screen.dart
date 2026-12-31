import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/store_models.dart';
import '../providers/stores_providers.dart';

/// Store Locator list screen strictly matching Figma `398:84122`.
class StoresLocatorScreen extends ConsumerStatefulWidget {
  const StoresLocatorScreen({super.key});

  @override
  ConsumerState<StoresLocatorScreen> createState() =>
      _StoresLocatorScreenState();
}

class _StoresLocatorScreenState extends ConsumerState<StoresLocatorScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatHours(Map<String, dynamic>? hoursMap, String fallback) {
    if (hoursMap == null || hoursMap.isEmpty) return fallback;
    final open = hoursMap['open'];
    final close = hoursMap['close'];
    if (open != null && close != null) {
      return '$open–$close';
    }
    return fallback;
  }

  void _openStoreDetails(StoreModel store) {
    context.push('/stores/${store.id}');
  }

  @override
  Widget build(BuildContext context) {
    final selectedStore = ref.watch(selectedStoreProvider);
    final storesAsync = ref.watch(storesListProvider);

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
              // Navigation bar matching Figma `398:84136`
              SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Find a store',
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
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/home');
                          }
                        },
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

              // Selected store header matching Figma `398:84162`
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
                            fontWeight: FontWeight.w400,
                            color: AppColors.labelSecondary,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => ref.invalidate(storesListProvider),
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
                      selectedStore?.name ?? 'Select a store below',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 20 / 15,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                  children: [
                    // Pill search bar matching Figma `398:84168`
                    Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.fillSecondary,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search,
                            size: 20,
                            color: AppColors.labelVibrantSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) => ref
                                  .read(storeSearchQueryProvider.notifier)
                                  .setQuery(value),
                              style: const TextStyle(
                                fontSize: 17,
                                letterSpacing: -0.08,
                                color: AppColors.labelPrimary,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                hintText: 'City or ZIP code',
                                hintStyle: TextStyle(
                                  fontSize: 17,
                                  letterSpacing: -0.08,
                                  color: AppColors.labelVibrantSecondary,
                                ),
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.mic,
                            size: 20,
                            color: AppColors.labelPrimary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section heading & subtitle (`398:84173`, `398:84174`)
                    const Text(
                      'Stores near you',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        height: 26 / 22,
                        letterSpacing: -0.26,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Choose where you shop for store-specific prices, availability and pickup times.',
                      style: AppTypography.bodySecondary,
                    ),
                    const SizedBox(height: 16),

                    storesAsync.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.actionPrimary,
                          ),
                        ),
                      ),
                      error: (err, _) => Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.errorSurface,
                          borderRadius: BorderRadius.circular(AppRadii.input),
                          border: Border.all(color: AppColors.errorBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Could not load stores',
                              style: AppTypography.compactTitle.copyWith(
                                color: AppColors.textDangerAccessible,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              err.toString(),
                              style: AppTypography.errorCaption,
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(storesListProvider),
                              child: const Text(
                                'Retry',
                                style: TextStyle(color: AppColors.actionPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      data: (stores) {
                        if (stores.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(
                              child: Text(
                                'No active stores matched your search.',
                                style: AppTypography.bodySecondary,
                              ),
                            ),
                          );
                        }
                        return Column(
                          children: [
                            for (int i = 0; i < stores.length; i++) ...[
                              if (i > 0) const SizedBox(height: 16),
                              _StoreCard(
                                store: stores[i],
                                isSelected: selectedStore?.id == stores[i].id,
                                formatHours: _formatHours,
                                onSelect: () => _openStoreDetails(stores[i]),
                              ),
                            ],
                          ],
                        );
                      },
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
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({
    required this.store,
    required this.isSelected,
    required this.formatHours,
    required this.onSelect,
  });

  final StoreModel store;
  final bool isSelected;
  final String Function(Map<String, dynamic>?, String) formatHours;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final distancePrefix = store.distanceMi != null
        ? '${store.distanceMi!.toStringAsFixed(1)} mi \u00b7 '
        : '';
    final streetLine = '$distancePrefix${store.address ?? ''}'.trim();
    final cityLine = store.formattedCityStateZip;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(
          color: isSelected ? AppColors.actionPrimary : AppColors.cardBorder,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onSelect,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SvgPicture.asset(
                  AppAssets.iconStoreLocation,
                  width: 24,
                  height: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.name,
                        style: AppTypography.contactValue,
                      ),
                      const SizedBox(height: 6),
                      if (streetLine.isNotEmpty)
                        Text(
                          streetLine,
                          style: AppTypography.bodySecondary,
                        ),
                      if (cityLine.isNotEmpty)
                        Text(
                          cityLine,
                          style: AppTypography.bodySecondary,
                        ),
                    ],
                  ),
                ),
                SvgPicture.asset(
                  AppAssets.iconChevronRight,
                  width: 20,
                  height: 20,
                ),
              ],
            ),
          ),

          if (store.groceryHours != null ||
              (store.opensAt != null && store.closesAt != null)) ...[
            const SizedBox(height: 12),
            Text(
              'Groceries \u00b7 ${formatHours(store.groceryHours, '${store.opensAt ?? ''}\u2013${store.closesAt ?? ''}')}',
              style: AppTypography.bodySecondary.copyWith(
                color: AppColors.labelPrimary,
              ),
            ),
          ],

          if (store.kitchenHours != null) ...[
            const SizedBox(height: 8),
            Text(
              'Fresh Kitchen \u00b7 ${formatHours(store.kitchenHours, '')}',
              style: AppTypography.bodySecondary.copyWith(
                color: AppColors.labelPrimary,
              ),
            ),
          ],

          if (store.pickupAvailable != false) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.successBannerBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pickup available',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 20 / 15,
                      color: AppColors.actionPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Choose an available time at checkout.',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      height: 19 / 14,
                      color: AppColors.actionPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: OutlinedButton(
              onPressed: onSelect,
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surfaceWhite,
                side: const BorderSide(color: AppColors.buttonOutlineBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              child: const Text(
                'View store details',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                  height: 22 / 17,
                  letterSpacing: -0.43,
                  color: AppColors.actionPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
