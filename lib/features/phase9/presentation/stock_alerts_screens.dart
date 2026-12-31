import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../phase8/presentation/order_detail_screens.dart';
import '../data/phase9_repository.dart';
import 'providers/phase9_providers.dart';

/// Subscribe to Back-in-Stock alert matching Figma `396:29986`
/// (`Restock — channel selection` → `You'll be notified`).
class NotifyMeScreen extends ConsumerStatefulWidget {
  const NotifyMeScreen({
    super.key,
    required this.productId,
    required this.productName,
    this.image,
  });

  final int productId;
  final String productName;
  final String? image;

  @override
  ConsumerState<NotifyMeScreen> createState() => _NotifyMeScreenState();
}

class _NotifyMeScreenState extends ConsumerState<NotifyMeScreen> {
  bool _inApp = true;
  bool _busy = false;
  bool _saved = false;

  Future<void> _confirm() async {
    final isAuth = ref.read(authControllerProvider).isAuthenticated;
    if (!isAuth) {
      context.push('/welcome');
      return;
    }
    setState(() => _busy = true);
    try {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null) return;
      await ref
          .read(phase9RepositoryProvider)
          .createStockAlert(storeId: storeId, productId: widget.productId);
      ref.invalidate(stockAlertsProvider);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _saved = true;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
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
  Widget build(BuildContext context) {
    if (_saved) {
      return Phase8Scaffold(
        title: 'Notify me',
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 28),
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.successBannerBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_active_outlined,
                    size: 32,
                    color: AppColors.actionPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "You'll be notified",
                textAlign: TextAlign.center,
                style: AppTypography.sheetHeading,
              ),
              const SizedBox(height: 6),
              Text(
                "We'll let you know when ${widget.productName} is available at your selected store.",
                textAlign: TextAlign.center,
                style: AppTypography.bodySecondary,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => context.pushReplacement('/stock-alerts'),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.actionPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'Manage stock alerts',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () => context.pop(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'Done',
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
        ),
      );
    }

    return Phase8Scaffold(
      title: 'Notify me',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (widget.image != null && widget.image!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 1.6,
                  child: Image.network(widget.image!, fit: BoxFit.cover),
                ),
              ),
            const SizedBox(height: 14),
            Text(
              widget.productName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.labelPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8DB),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Sold out at your selected store',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandOliveHeading,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.actionPrimary,
                title: const Text(
                  'In-app alerts',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Always available in your notification inbox',
                  style: TextStyle(fontSize: 12),
                ),
                value: _inApp,
                onChanged: (v) => setState(() => _inApp = v),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'This alert is only for this store.',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.labelVibrantSecondary,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => context.push('/notifications/preferences'),
                child: const Text(
                  'Manage notification preferences',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.actionPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _busy ? null : _confirm,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: Text(
                  _busy ? 'Saving...' : 'Confirm alert',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: () => context.pop(),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Not now',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.labelPrimary,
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

/// Manage active stock alerts matching Figma `396:29986`.
class StockAlertsListScreen extends ConsumerWidget {
  const StockAlertsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsAsync = ref.watch(stockAlertsProvider);

    return Phase8Scaffold(
      title: 'Stock alerts',
      body: alertsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(err.toString(), style: AppTypography.errorCaption),
          ),
        ),
        data: (alerts) {
          if (alerts.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_off_outlined,
                      size: 44,
                      color: AppColors.actionPrimary,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No active stock alerts',
                      style: AppTypography.sheetHeading,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "You'll see restock alerts here when you tap Notify me on sold-out items.",
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySecondary,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => context.push('/favorites'),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColors.actionPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: const Text(
                          'View favorites',
                          style: TextStyle(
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
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              const Text(
                'Your stock alerts',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final alert in alerts) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.productName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      if (alert.storeName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          alert.storeName!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.labelVibrantSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: ElevatedButton(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(phase9RepositoryProvider)
                                  .deleteStockAlert(alert.id);
                              ref.invalidate(stockAlertsProvider);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
                                ..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 3),
                                    persist: false,
                                    behavior: SnackBarBehavior.floating,
                                    content: Text(
                                      '${alert.productName} alert cancelled',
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
                            'Cancel alert',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}
