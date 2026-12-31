import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/widgets/auth_widgets.dart';
import '../../../phase7/presentation/providers/cart_controller.dart';
import '../../data/models/store_models.dart';
import '../providers/stores_providers.dart';

/// Store Details screen matching Figma `398:84216` (normal) and `398:84293`
/// (holiday / kitchen closed variant driven by `store.holidayNote` /
/// `store.kitchenClosedToday`).
class StoreDetailScreen extends ConsumerWidget {
  const StoreDetailScreen({super.key, required this.storeId});

  final int storeId;

  String _formatHours(Map<String, dynamic>? hours, String fallback) {
    if (hours == null || hours.isEmpty) return fallback;
    final open = hours['open'];
    final close = hours['close'];
    if (open != null && close != null) {
      return '$open\u2013$close';
    }
    return fallback;
  }

  void _copyWithNotice(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied: $value'),
        backgroundColor: AppColors.actionPrimary,
      ),
    );
  }

  Future<void> _openDirections(BuildContext context, StoreModel store) async {
    final fullAddress = [store.address, store.formattedCityStateZip]
        .where((e) => e != null && e.trim().isNotEmpty)
        .map((e) => e!.trim().replaceAll(RegExp(r'\s+'), ' '))
        .join(', ');
    final label = store.name.trim().isNotEmpty ? store.name.trim() : fullAddress;
    final lat = store.latitude;
    final lng = store.longitude;

    final candidates = <Uri>[];
    if (lat != null && lng != null) {
      final encodedLabel = Uri.encodeComponent(label);
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        candidates.add(Uri.parse('geo:$lat,$lng?q=$lat,$lng($encodedLabel)'));
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        candidates.add(
          Uri.parse('https://maps.apple.com/?ll=$lat,$lng&q=$encodedLabel'),
        );
      }
      candidates.add(
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
      );
    } else if (fullAddress.isNotEmpty) {
      final encodedAddress = Uri.encodeComponent(fullAddress);
      candidates.add(
        Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$encodedAddress',
        ),
      );
    }

    for (final uri in candidates) {
      try {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return;
      } catch (_) {
        // Try next fallback candidate.
      }
    }

    if (!context.mounted) return;
    final fallbackText = fullAddress.isNotEmpty
        ? fullAddress
        : (lat != null && lng != null ? '$lat, $lng' : store.name);
    _copyWithNotice(context, 'Location', fallbackText);
  }

  Future<void> _callStore(BuildContext context, String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isNotEmpty) {
      final uri = Uri(scheme: 'tel', path: cleaned);
      try {
        final launched = await launchUrl(uri);
        if (launched) return;
      } catch (_) {
        // Fall back to copying phone number below.
      }
    }
    if (!context.mounted) return;
    _copyWithNotice(context, 'Phone', phone);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStore = ref.watch(selectedStoreProvider);
    final detailAsync = ref.watch(storeDetailProvider(storeId));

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
              // Navigation bar
              SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Store details',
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
                            context.go('/stores');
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

              // Shopping from bar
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
                          onTap: () => context.pop(),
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
                      selectedStore?.name ?? 'Select a store',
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
                child: detailAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.actionPrimary,
                    ),
                  ),
                  error: (err, _) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Could not load store details',
                          style: AppTypography.compactTitle.copyWith(
                            color: AppColors.textDangerAccessible,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          err.toString(),
                          textAlign: TextAlign.center,
                          style: AppTypography.errorCaption,
                        ),
                        const SizedBox(height: 16),
                        AuthPrimaryButton(
                          label: 'Retry',
                          onPressed: () =>
                              ref.invalidate(storeDetailProvider(storeId)),
                        ),
                      ],
                    ),
                  ),
                  data: (store) => _StoreDetailBody(
                    store: store,
                    formatHours: _formatHours,
                    onDirections: () => _openDirections(context, store),
                    onCall: store.phone != null && store.phone!.isNotEmpty
                        ? () => _callStore(context, store.phone!)
                        : null,
                    onSelectStore: () async {
                      final cart = ref.read(cartControllerProvider).asData?.value;
                      if (cart != null &&
                          !cart.isEmpty &&
                          cart.storeId != null &&
                          cart.storeId != store.id) {
                        final switched = await context.push<bool>(
                          '/cart/switch-store',
                          extra: {
                            'storeId': store.id,
                            'storeName': store.name,
                          },
                        );
                        if (switched == true && context.mounted) {
                          ref
                              .read(selectedStoreProvider.notifier)
                              .select(store);
                          context.push(
                            '/stores/${store.id}/selected',
                            extra: store,
                          );
                        }
                        return;
                      }
                      ref.read(selectedStoreProvider.notifier).select(store);
                      context.push('/stores/${store.id}/selected', extra: store);
                    },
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

class _StoreDetailBody extends StatelessWidget {
  const _StoreDetailBody({
    required this.store,
    required this.formatHours,
    required this.onDirections,
    required this.onCall,
    required this.onSelectStore,
  });

  final StoreModel store;
  final String Function(Map<String, dynamic>?, String) formatHours;
  final VoidCallback onDirections;
  final VoidCallback? onCall;
  final VoidCallback onSelectStore;

  @override
  Widget build(BuildContext context) {
    final bool isKitchenClosed = store.kitchenClosedToday == true;
    final bool hasHoliday =
        (store.holidayNote != null && store.holidayNote!.trim().isNotEmpty) ||
        isKitchenClosed ||
        store.closedToday == true;

    final String fullAddress = [store.address, store.formattedCityStateZip]
        .where((e) => e != null && e.isNotEmpty)
        .join(', ');
    final String distanceText = store.distanceMi != null
        ? '${store.distanceMi!.toStringAsFixed(1)} mi'
        : '';

    final String groceryHoursStr = formatHours(
      store.groceryHours,
      store.opensAt != null && store.closesAt != null
          ? '${store.opensAt}\u2013${store.closesAt}'
          : 'Check store hours',
    );
    final String kitchenHoursStr = formatHours(
      store.kitchenHours,
      'Check kitchen hours',
    );
    final String pickupHoursStr = formatHours(
      store.pickupHours,
      groceryHoursStr,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        Text(
          store.name,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 26 / 22,
            letterSpacing: -0.26,
            color: AppColors.labelPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          hasHoliday
              ? [fullAddress, distanceText].where((e) => e.isNotEmpty).join(' \u00b7 ')
              : (distanceText.isNotEmpty ? '$distanceText away' : fullAddress),
          style: AppTypography.bodySecondary,
        ),
        const SizedBox(height: 16),

        if (hasHoliday) ...[
          // Holiday hours banner matching Figma `398:84293`
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E6),
              borderRadius: BorderRadius.circular(AppRadii.input),
              border: Border.all(color: const Color(0xFFE8DFC5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Holiday hours today',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF7A4F01),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  store.holidayNote?.trim().isNotEmpty == true
                      ? store.holidayNote!.trim()
                      : (isKitchenClosed
                            ? 'Groceries remain open. Fresh Kitchen is closed today.'
                            : 'This store has modified holiday hours today.'),
                  style: const TextStyle(
                    fontSize: 14,
                    height: 19 / 14,
                    color: Color(0xFF7A4F01),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Hours & Kitchen Closed Card (`398:84293`)
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Grocery hours', style: AppTypography.compactTitle),
                const SizedBox(height: 6),
                Text(
                  'Today \u00b7 $groceryHoursStr',
                  style: AppTypography.bodySecondary.copyWith(
                    color: AppColors.labelPrimary,
                  ),
                ),
                if (isKitchenClosed) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorSurface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fresh Kitchen closed',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDangerAccessible,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Kitchen items are not available for pickup today.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 19 / 14,
                            color: AppColors.textDangerAccessible,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Pickup availability',
                  style: AppTypography.compactTitle,
                ),
                const SizedBox(height: 6),
                Text(
                  isKitchenClosed
                      ? 'Groceries only \u00b7 $pickupHoursStr'
                      : 'Daily \u00b7 $pickupHoursStr',
                  style: AppTypography.bodySecondary.copyWith(
                    color: AppColors.labelPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Regular hours resume tomorrow',
                  style: AppTypography.compactTitle,
                ),
                const SizedBox(height: 8),
                Text(
                  'Groceries & pickup \u00b7 $groceryHoursStr',
                  style: AppTypography.bodySecondary.copyWith(
                    color: AppColors.labelPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Fresh Kitchen \u00b7 $kitchenHoursStr',
                  style: AppTypography.bodySecondary.copyWith(
                    color: AppColors.labelPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _OutlinePillButton(label: 'Directions', onPressed: onDirections),
          if (store.phone != null && store.phone!.isNotEmpty) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: onCall,
              child: Text(
                store.phone!,
                style: AppTypography.bodySecondary,
              ),
            ),
          ],
        ] else ...[
          // Normal Store Details Address + Actions Card (`398:84216`)
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (store.address != null && store.address!.isNotEmpty) ...[
                  Text(store.address!, style: AppTypography.contactValue),
                  const SizedBox(height: 4),
                ],
                if (store.formattedCityStateZip.isNotEmpty)
                  Text(
                    store.formattedCityStateZip,
                    style: AppTypography.bodySecondary,
                  ),
                const SizedBox(height: 12),
                _OutlinePillButton(
                  label: 'Directions',
                  onPressed: onDirections,
                ),
                if (store.phone != null && store.phone!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    store.phone!,
                    style: AppTypography.bodySecondary.copyWith(
                      color: AppColors.labelPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _OutlinePillButton(label: 'Call store', onPressed: onCall),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Normal Hours Card (`398:84216`)
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Grocery hours', style: AppTypography.compactTitle),
                const SizedBox(height: 4),
                Text(
                  'Daily \u00b7 $groceryHoursStr',
                  style: AppTypography.bodySecondary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Fresh Kitchen hours',
                  style: AppTypography.compactTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  'Daily \u00b7 $kitchenHoursStr',
                  style: AppTypography.bodySecondary,
                ),
                const SizedBox(height: 12),
                const Text('Pickup hours', style: AppTypography.compactTitle),
                const SizedBox(height: 4),
                Text(
                  'Daily \u00b7 $pickupHoursStr',
                  style: AppTypography.bodySecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (store.pickupAvailable != false)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.successBannerBg,
                borderRadius: BorderRadius.circular(AppRadii.input),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pickup available',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.actionPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Choose a pickup time when the kitchen is open for kitchen items.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 19 / 14,
                      color: AppColors.actionPrimary,
                    ),
                  ),
                ],
              ),
            ),
        ],

        const SizedBox(height: 16),
        AuthPrimaryButton(label: 'Select store', onPressed: onSelectStore),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: child,
    );
  }
}

class _OutlinePillButton extends StatelessWidget {
  const _OutlinePillButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 42,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surfaceWhite,
          side: const BorderSide(color: AppColors.buttonOutlineBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.32,
            color: AppColors.actionPrimary,
          ),
        ),
      ),
    );
  }
}
