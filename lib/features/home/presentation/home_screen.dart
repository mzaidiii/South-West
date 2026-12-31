import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../addresses/presentation/providers/addresses_controller.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../catalog/data/models/catalog_models.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../catalog/presentation/screens/product_detail_sheet.dart';
import '../../catalog/presentation/widgets/product_card.dart';
import '../../phase7/presentation/providers/cart_controller.dart';
import '../../stores/presentation/providers/stores_providers.dart';

/// Main Home Dashboard strictly matching Figma `5:11939` / `5:11721`
/// and wired live to `GET /home?store_id=<id>&mode=<delivery|pickup>`.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.onSwitchTab});

  final ValueChanged<int>? onSwitchTab;

  void _showProductSheet(BuildContext context, ProductItemModel item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProductDetailSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final selectedStore = ref.watch(selectedStoreProvider);
    final allStoresAsync = ref.watch(allStoresProvider);
    final effectiveStoreId = ref.watch(effectiveStoreIdProvider).asData?.value;
    final mode = ref.watch(fulfillmentModeProvider);
    final homeAsync = ref.watch(homePayloadProvider);
    final cartCount = ref.watch(cartControllerProvider).asData?.value.itemCount ?? 0;
    final addressesAsync = auth.isAuthenticated
        ? ref.watch(addressesControllerProvider)
        : null;

    final allStores = allStoresAsync.asData?.value ?? const [];
    final matchedStore = effectiveStoreId == null
        ? null
        : allStores.where((s) => s.id == effectiveStoreId).firstOrNull;
    final effectiveStoreName =
        selectedStore?.name ??
        matchedStore?.name ??
        allStores.firstOrNull?.name ??
        'Choose a store';

    final savedAddresses = addressesAsync?.asData?.value ?? const [];
    final defaultAddress = savedAddresses.isEmpty
        ? null
        : savedAddresses.firstWhere(
            (a) => a.isDefault,
            orElse: () => savedAddresses.first,
          );
    final deliveringToText = mode == 'delivery'
        ? (defaultAddress?.line1 ??
              (auth.isAuthenticated
                  ? 'Add delivery address'
                  : 'Sign in to add address'))
        : effectiveStoreName;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.34, 0.48],
          colors: [
            AppColors.tileAccentYellow,
            AppColors.brandYellowBg,
            AppColors.surfaceWhite,
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.actionPrimary,
          onRefresh: () async {
            ref.invalidate(homePayloadProvider);
            await ref.read(homePayloadProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 100),
            children: [
              // Header: Delivering to + ETA + Profile button (`5:11939`)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (mode == 'delivery') {
                            if (auth.isAuthenticated) {
                              context.push('/addresses');
                            } else {
                              context.push('/welcome');
                            }
                          } else {
                            context.push('/stores');
                          }
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mode == 'delivery'
                                  ? 'Delivering to'
                                  : 'Pickup from',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.labelSecondary,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 16,
                                  color: AppColors.labelPrimary,
                                ),
                                const SizedBox(width: 2),
                                Flexible(
                                  child: Text(
                                    deliveringToText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.labelPrimary,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down,
                                  size: 18,
                                  color: AppColors.labelPrimary,
                                ),
                              ],
                            ),
                            homeAsync.maybeWhen(
                              data: (data) => data.etaText != null
                                  ? Text(
                                      'Arriving in ${data.etaText}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.actionPrimary,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                              orElse: () => const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Delivery / Pickup segmented pill toggle
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ModePill(
                            label: 'Delivery',
                            selected: mode == 'delivery',
                            onTap: () => ref
                                .read(fulfillmentModeProvider.notifier)
                                .setMode('delivery'),
                          ),
                          _ModePill(
                            label: 'Pickup',
                            selected: mode == 'pickup',
                            onTap: () => ref
                                .read(fulfillmentModeProvider.notifier)
                                .setMode('pickup'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => context.push('/cart'),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shopping_cart_outlined,
                              size: 19,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                          if (cartCount > 0)
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.actionPrimary,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '$cartCount',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => context.push('/profile'),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person_outline,
                          size: 20,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Shopping from / Change Store bar (`5:11939`)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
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
                            effectiveStoreName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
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
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.actionPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Search bar pill (`5:11939`) -> opens `/search`
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: GestureDetector(
                  onTap: () => context.push('/search'),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.search,
                          size: 20,
                          color: AppColors.labelVibrantSecondary,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Search organic veggies, kitchen...',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.labelVibrantSecondary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.mic_none,
                          size: 20,
                          color: AppColors.labelPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Section tabs: Groceries | Fresh Kitchen | Catering (`5:11721`)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: Row(
                  children: [
                    _SectionPill(
                      label: 'Groceries',
                      selected: true,
                      onTap: () => onSwitchTab?.call(1),
                    ),
                    const SizedBox(width: 8),
                    _SectionPill(
                      label: 'Fresh Kitchen',
                      selected: false,
                      onTap: () => context.push('/kitchen'),
                    ),
                    const SizedBox(width: 8),
                    _SectionPill(
                      label: 'Catering',
                      selected: false,
                      onTap: () => context.push('/catering'),
                    ),
                  ],
                ),
              ),

              // Dynamic Home Payload
              homeAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.actionPrimary,
                    ),
                  ),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        'Could not load home feed',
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
                        onPressed: () => ref.invalidate(homePayloadProvider),
                        child: const Text(
                          'Retry',
                          style: TextStyle(color: AppColors.actionPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                data: (home) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Promo banner carousel (`banners` from GET /home)
                    if (home.banners.isNotEmpty)
                      _BannerCard(banner: home.banners.first),

                    // Circular Categories Row (`5:11939`)
                    if (home.categories.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 92,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: home.categories.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: 14),
                          itemBuilder: (context, i) {
                            final cat = home.categories[i];
                            return GestureDetector(
                              onTap: () => context.push(
                                '/categories/${cat.id}',
                                extra: cat.name,
                              ),
                              child: SizedBox(
                                width: 64,
                                child: Column(
                                  children: [
                                    Container(
                                      width: 58,
                                      height: 58,
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceWhite,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.cardBorder,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: cat.image != null
                                          ? Image.network(
                                              cat.image!,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  const Icon(
                                                    Icons.eco_outlined,
                                                    color:
                                                        AppColors.actionPrimary,
                                                  ),
                                            )
                                          : const Icon(
                                              Icons.eco_outlined,
                                              color: AppColors.actionPrimary,
                                            ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      cat.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.labelPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],

                    // Buy again (`recently_bought` from GET /home)
                    if (home.recentlyBought.isNotEmpty)
                      _ProductHorizontalSection(
                        title: 'Buy again',
                        items: home.recentlyBought,
                        onSeeAll: () => onSwitchTab?.call(1),
                        onItemTap: (item) => _showProductSheet(context, item),
                      ),

                    // Today's kitchen menu (`kitchen_menu` from GET /home)
                    if (home.kitchenMenu.isNotEmpty)
                      _ProductHorizontalSection(
                        title: "Today's kitchen menu",
                        items: home.kitchenMenu,
                        onSeeAll: () => context.push('/kitchen'),
                        onItemTap: (item) => _showProductSheet(context, item),
                      ),

                    // Popular products (`popular_products` from GET /home)
                    if (home.popularProducts.isNotEmpty)
                      _ProductHorizontalSection(
                        title: 'Popular products',
                        items: home.popularProducts,
                        onSeeAll: () => onSwitchTab?.call(1),
                        onItemTap: (item) => _showProductSheet(context, item),
                      ),

                    // Frequently bought / quick links (`5:11939`)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: _QuickTile(
                              label: 'Coupons',
                              onTap: () => context.push('/coupons'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickTile(
                              label: 'Weekly ads',
                              onTap: () => context.push('/weekly-specials'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickTile(
                              label: 'Recipes',
                              onTap: () => context.push('/recipes'),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (home.banners.isEmpty &&
                        home.categories.isEmpty &&
                        home.kitchenMenu.isEmpty &&
                        home.popularProducts.isEmpty &&
                        home.recentlyBought.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: Text(
                            'No featured items returned for this store yet.',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySecondary,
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
}

class _ModePill extends StatelessWidget {
  const _ModePill({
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.actionPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.labelPrimary,
          ),
        ),
      ),
    );
  }
}

class _SectionPill extends StatelessWidget {
  const _SectionPill({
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
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner});

  final HomeBannerModel banner;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFCD9B6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  banner.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.labelPrimary,
                  ),
                ),
                if (banner.subtitle != null && banner.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    banner.subtitle!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondaryAccessible,
                    ),
                  ),
                ],
                if (banner.ctaLabel != null && banner.ctaLabel!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.actionPrimary,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      banner.ctaLabel!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (banner.image != null) ...[
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                banner.image!,
                width: 84,
                height: 84,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProductHorizontalSection extends StatelessWidget {
  const _ProductHorizontalSection({
    required this.title,
    required this.items,
    required this.onSeeAll,
    required this.onItemTap,
  });

  final String title;
  final List<ProductItemModel> items;
  final VoidCallback onSeeAll;
  final ValueChanged<ProductItemModel> onItemTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              GestureDetector(
                onTap: onSeeAll,
                child: const Text(
                  'See all',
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
        SizedBox(
          height: 256,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => ProductCard(
              item: items[i],
              width: 148,
              onTap: () => onItemTap(items[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F3DC),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward,
              size: 16,
              color: AppColors.labelPrimary,
            ),
          ],
        ),
      ),
    );
  }
}
