import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../phase8/presentation/orders_tab_screen.dart';
import 'home_screen.dart';

/// Main 4-tab floating navigation shell matching Figma `5:11721` / `5:11939`:
/// **Home · Categories · Orders · Rewards**.
class HomeShellScreen extends ConsumerStatefulWidget {
  const HomeShellScreen({super.key});

  @override
  ConsumerState<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends ConsumerState<HomeShellScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final Widget body;
    switch (_index) {
      case 0:
        body = HomeScreen(
          onSwitchTab: (i) => setState(() => _index = i),
        );
      case 1:
        body = const _CategoriesTabView();
      case 2:
        body = const OrdersTabScreen();
      default:
        body = const _PendingFeatureTab(
          title: 'Rewards',
          subtitle:
              'Blocked pending backend loyalty/rewards API endpoints (see PROJECT_DOC.md G3).',
          icon: Icons.account_balance_wallet_outlined,
        );
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: Stack(
        children: [
          body,
          // Floating bottom tab bar matching Figma `5:11939`
          Positioned(
            left: 20,
            right: 20,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Container(
                height: 60,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                  border: Border.all(
                    color: AppColors.cardBorder.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    _NavTabItem(
                      label: 'Home',
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home,
                      selected: _index == 0,
                      onTap: () => setState(() => _index = 0),
                    ),
                    _NavTabItem(
                      label: 'Categories',
                      icon: Icons.grid_view_outlined,
                      activeIcon: Icons.grid_view,
                      selected: _index == 1,
                      onTap: () => setState(() => _index = 1),
                    ),
                    _NavTabItem(
                      label: 'Orders',
                      icon: Icons.shopping_cart_outlined,
                      activeIcon: Icons.shopping_cart,
                      selected: _index == 2,
                      onTap: () => setState(() => _index = 2),
                    ),
                    _NavTabItem(
                      label: 'Rewards',
                      icon: Icons.account_balance_wallet_outlined,
                      activeIcon: Icons.account_balance_wallet,
                      selected: _index == 3,
                      onTap: () => setState(() => _index = 3),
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

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          decoration: BoxDecoration(
            color: selected ? AppColors.successBannerBg : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? activeIcon : icon,
                size: 22,
                color: selected
                    ? AppColors.actionPrimary
                    : AppColors.labelPrimary,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.actionPrimary
                      : AppColors.labelPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoriesTabView extends ConsumerWidget {
  const _CategoriesTabView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.35],
          colors: [AppColors.tileAccentYellow, AppColors.surfaceWhite],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Categories', style: AppTypography.screenTitle),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => context.push('/search'),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.search,
                        size: 20,
                        color: AppColors.labelVibrantSecondary,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Search organic veggies, kitchen...',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: categoriesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.actionPrimary,
                    ),
                  ),
                  error: (err, _) => Center(
                    child: Text(
                      'Could not load categories: $err',
                      style: AppTypography.errorCaption,
                    ),
                  ),
                  data: (categories) {
                    if (categories.isEmpty) {
                      return const Center(
                        child: Text(
                          'No active categories found for this store.',
                          style: AppTypography.bodySecondary,
                        ),
                      );
                    }
                    return GridView.builder(
                      itemCount: categories.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.5,
                          ),
                      itemBuilder: (context, i) {
                        final cat = categories[i];
                        return InkWell(
                          onTap: () => context.push(
                            '/categories/${cat.id}',
                            extra: cat.name,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Icon(
                                  Icons.local_grocery_store_outlined,
                                  color: AppColors.actionPrimary,
                                  size: 24,
                                ),
                                Text(
                                  cat.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.compactTitle,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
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

class _PendingFeatureTab extends ConsumerWidget {
  const _PendingFeatureTab({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 100),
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
                child: Icon(icon, size: 30, color: AppColors.actionPrimary),
              ),
              const SizedBox(height: 16),
              Text(title, style: AppTypography.sheetHeading),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppTypography.bodySecondary,
              ),
              if (auth.isGuest) ...[
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () => context.go('/welcome'),
                  child: const Text(
                    'Sign in / Sign up',
                    style: TextStyle(color: AppColors.actionPrimary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
