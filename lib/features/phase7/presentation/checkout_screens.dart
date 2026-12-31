import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../addresses/presentation/providers/addresses_controller.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../phase8/data/phase8_repository.dart';
import '../../phase8/presentation/providers/orders_providers.dart';
import '../../stores/data/models/store_models.dart';
import '../../stores/data/stores_repository.dart';
import '../../stores/presentation/providers/stores_providers.dart';
import '../data/models/phase7_models.dart';
import '../data/phase7_repository.dart';
import 'providers/cart_controller.dart';

/// Shared yellow-to-white gradient shell used across Phase 7 Checkout screens.
class _CheckoutScaffold extends StatelessWidget {
  const _CheckoutScaffold({required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.22, 0.34],
            colors: [
              AppColors.tileAccentYellow,
              AppColors.brandYellowBg,
              AppColors.surfaceWhite,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(
                        Icons.chevron_left,
                        size: 28,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// Checkout Delivery / Pickup Options screen matching Figma `5:14739`.
class CheckoutDeliveryOptionsScreen extends ConsumerWidget {
  const CheckoutDeliveryOptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(checkoutDraftProvider);
    final addressesAsync = ref.watch(addressesControllerProvider);
    final selectedStore = ref.watch(selectedStoreProvider);

    final addresses = addressesAsync.asData?.value ?? const [];
    final defaultAddress = addresses.isEmpty
        ? null
        : addresses.firstWhere(
            (a) => a.id == draft.addressId,
            orElse: () => addresses.firstWhere(
              (a) => a.isDefault,
              orElse: () => addresses.first,
            ),
          );

    return _CheckoutScaffold(
      title: draft.fulfillment == 'delivery' ? 'Delivery' : 'Pickup',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            const Text(
              'Delivery or pickup',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.labelPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F7),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeTab(
                      label: 'Delivery',
                      selected: draft.fulfillment == 'delivery',
                      onTap: () => ref
                          .read(checkoutDraftProvider.notifier)
                          .update(draft.copyWith(fulfillment: 'delivery')),
                    ),
                  ),
                  Expanded(
                    child: _ModeTab(
                      label: 'Pickup',
                      selected: draft.fulfillment == 'pickup',
                      onTap: () => ref
                          .read(checkoutDraftProvider.notifier)
                          .update(draft.copyWith(fulfillment: 'pickup')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (draft.fulfillment == 'delivery') ...[
              const Text(
                'Delivery address',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => context.push('/addresses'),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.actionPrimary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          defaultAddress != null
                              ? '${defaultAddress.line1}, ${defaultAddress.city}'
                              : 'Add a delivery address',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.gray2),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Delivery speed',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 8),
              _SpeedTile(
                title: 'Express',
                subtitle: 'Faster delivery window (fee shown at review)',
                selected:
                    draft.scheduledFor == null &&
                    draft.deliverySpeed == 'express',
                onTap: () => ref
                    .read(checkoutDraftProvider.notifier)
                    .update(
                      draft.copyWith(
                        deliverySpeed: 'express',
                        clearSchedule: true,
                      ),
                    ),
              ),
              const SizedBox(height: 8),
              _SpeedTile(
                title: 'Standard',
                subtitle: 'Regular delivery window',
                selected:
                    draft.scheduledFor == null &&
                    draft.deliverySpeed == 'standard',
                onTap: () => ref
                    .read(checkoutDraftProvider.notifier)
                    .update(
                      draft.copyWith(
                        deliverySpeed: 'standard',
                        clearSchedule: true,
                      ),
                    ),
              ),
            ] else ...[
              const Text(
                'Pickup location',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => context.push('/stores'),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.storefront_outlined,
                        color: AppColors.actionPrimary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          selectedStore?.name ?? 'Select a store',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.gray2),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 8),
            _SpeedTile(
              title: 'Schedule for later',
              subtitle: draft.scheduledFor != null
                  ? 'Selected: ${draft.scheduledFor}'
                  : 'Choose a common time slot for all items',
              selected: draft.scheduledFor != null,
              onTap: () async {
                final slot = await context.push<String>(
                  '/checkout/pickup-slots',
                );
                if (slot != null && context.mounted) {
                  ref
                      .read(checkoutDraftProvider.notifier)
                      .update(draft.copyWith(scheduledFor: slot));
                }
              },
            ),

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  if (draft.fulfillment == 'delivery' &&
                      defaultAddress == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please add a delivery address first.'),
                        backgroundColor: AppColors.textDangerAccessible,
                      ),
                    );
                    return;
                  }
                  if (defaultAddress != null) {
                    ref
                        .read(checkoutDraftProvider.notifier)
                        .update(draft.copyWith(addressId: defaultAddress.id));
                  }
                  context.push('/checkout/review');
                },
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Common Pickup / Schedule slot picker using live
/// `GET /stores/{id}/pickup-slots?date=...&cart_has_kitchen=...` (**G11**).
class CheckoutPickupSlotsScreen extends ConsumerStatefulWidget {
  const CheckoutPickupSlotsScreen({super.key});

  @override
  ConsumerState<CheckoutPickupSlotsScreen> createState() =>
      _CheckoutPickupSlotsScreenState();
}

class _CheckoutPickupSlotsScreenState
    extends ConsumerState<CheckoutPickupSlotsScreen> {
  late DateTime _selectedDate;
  String? _selectedStart;
  Future<StoreSlotsResponseModel>? _slotsFuture;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  void _load() async {
    final storeId = await ref.read(effectiveStoreIdProvider.future);
    final hasKitchen =
        ref.read(cartControllerProvider).asData?.value.hasKitchenItems ?? false;
    if (storeId == null || !mounted) return;
    setState(() {
      _selectedStart = null;
      _slotsFuture = ref
          .read(storesRepositoryProvider)
          .getPickupSlots(
            storeId: storeId,
            date: _isoDate(_selectedDate),
            cartHasKitchen: hasKitchen,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(now.year, now.month, now.day).add(Duration(days: i)),
    );
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return _CheckoutScaffold(
      title: 'Select time slot',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.successBannerBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'One pickup/delivery time for all items in your cart (groceries + Fresh Kitchen).',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.actionPrimary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: days.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final d = days[i];
                final selected =
                    d.year == _selectedDate.year &&
                    d.month == _selectedDate.month &&
                    d.day == _selectedDate.day;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedDate = d);
                    _load();
                  },
                  child: Container(
                    width: 58,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.actionPrimary
                          : AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? AppColors.actionPrimary
                            : AppColors.cardBorder,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          weekdays[d.weekday - 1],
                          style: TextStyle(
                            fontSize: 11,
                            color: selected
                                ? Colors.white70
                                : AppColors.labelVibrantSecondary,
                          ),
                        ),
                        Text(
                          '${d.day}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : AppColors.labelPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          if (_slotsFuture == null)
            const Center(
              child: CircularProgressIndicator(color: AppColors.actionPrimary),
            )
          else
            FutureBuilder<StoreSlotsResponseModel>(
              future: _slotsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(
                        color: AppColors.actionPrimary,
                      ),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Text(
                    'Could not load slots: ${snapshot.error}',
                    style: AppTypography.errorCaption,
                  );
                }
                final res = snapshot.data!;
                final available = res.slots.where((s) => s.available).toList();
                if (available.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      res.closedReason ??
                          'No common time slots available for this day.',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFC62828),
                      ),
                    ),
                  );
                }
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in available)
                      GestureDetector(
                        onTap: () => setState(() => _selectedStart = s.start),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedStart == s.start
                                ? AppColors.actionPrimary
                                : AppColors.surfaceWhite,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            border: Border.all(
                              color: _selectedStart == s.start
                                  ? AppColors.actionPrimary
                                  : AppColors.cardBorder,
                            ),
                          ),
                          child: Text(
                            s.start,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _selectedStart == s.start
                                  ? Colors.white
                                  : AppColors.labelPrimary,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _selectedStart == null
                  ? null
                  : () => context.pop(_selectedStart),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: AppColors.actionPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              child: const Text(
                'Confirm time slot',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Canonical Checkout Review screen matching Figma `275:4698`.
/// Calls live `POST /checkout/quote`, `POST /cart/coupon`, `DELETE /cart/coupon`.
/// Intentionally hides Tip (**G10**), Saved Cards / Apple Pay / Google Pay (**G4**),
/// and Reward Credit (**G3**).
class CheckoutReviewScreen extends ConsumerStatefulWidget {
  const CheckoutReviewScreen({super.key});

  @override
  ConsumerState<CheckoutReviewScreen> createState() =>
      _CheckoutReviewScreenState();
}

class _CheckoutReviewScreenState extends ConsumerState<CheckoutReviewScreen> {
  final TextEditingController _promoCtrl = TextEditingController();
  CheckoutQuoteModel? _quote;
  bool _loading = true;
  bool _applyingPromo = false;
  bool _placingOrder = false;
  String _paymentMethod = 'cod'; // cod | card (saved cards pending Q7 / G4)
  String? _idempotencyKey;
  String? _placeOrderError;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadQuote());
  }

  @override
  void dispose() {
    _promoCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadQuote() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null) {
        setState(() {
          _loading = false;
          _error = 'No active store selected.';
        });
        return;
      }
      final draft = ref.read(checkoutDraftProvider);
      final quote = await ref
          .read(phase7RepositoryProvider)
          .quoteCheckout(
            storeId: storeId,
            fulfillment: draft.fulfillment,
            addressId: draft.fulfillment == 'delivery' ? draft.addressId : null,
            deliverySpeed: draft.deliverySpeed,
            scheduledFor: draft.scheduledFor,
          );
      if (!mounted) return;
      setState(() {
        _quote = quote;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _applyPromo() async {
    final code = _promoCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() => _applyingPromo = true);
    try {
      await ref.read(cartControllerProvider.notifier).applyCoupon(code);
      await _loadQuote();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    } finally {
      if (mounted) setState(() => _applyingPromo = false);
    }
  }

  Future<void> _removePromo() async {
    setState(() => _applyingPromo = true);
    try {
      await ref.read(cartControllerProvider.notifier).removeCoupon();
      _promoCtrl.clear();
      await _loadQuote();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    } finally {
      if (mounted) setState(() => _applyingPromo = false);
    }
  }

  Future<void> _placeOrder() async {
    final quote = _quote;
    if (quote == null || _placingOrder) return;
    _idempotencyKey ??= const Uuid().v4();
    setState(() {
      _placingOrder = true;
      _placeOrderError = null;
    });
    try {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null) {
        setState(() {
          _placingOrder = false;
          _placeOrderError = 'No active store selected.';
        });
        return;
      }
      final draft = ref.read(checkoutDraftProvider);
      final order = await ref
          .read(phase8RepositoryProvider)
          .placeOrder(
            idempotencyKey: _idempotencyKey!,
            storeId: storeId,
            paymentMethod: _paymentMethod,
            fulfillment: draft.fulfillment,
            addressId: draft.fulfillment == 'delivery' ? draft.addressId : null,
            expectedTotal: quote.totals.total,
            deliverySpeed: draft.deliverySpeed,
            scheduledFor: draft.scheduledFor,
          );
      _idempotencyKey = null;
      ref.invalidate(cartControllerProvider);
      ref.invalidate(ordersListProvider);
      ref.invalidate(activeOrdersProvider);

      if (order.paymentUrl != null && order.paymentUrl!.isNotEmpty) {
        final uri = Uri.tryParse(order.paymentUrl!);
        if (uri != null && await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }

      if (!mounted) return;
      context.go('/orders/${order.id}/confirmed', extra: order);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _placingOrder = false;
        _placeOrderError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _placingOrder = false;
        _placeOrderError =
            'Order could not be placed. Your cart is saved \u2014 nothing was charged.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final quote = _quote;

    return _CheckoutScaffold(
      title: 'Checkout',
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.actionPrimary),
            )
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppTypography.errorCaption,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _loadQuote,
                      child: const Text(
                        'Retry',
                        style: TextStyle(color: AppColors.actionPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                if (quote!.warnings.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8DB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF2DF8A)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final w in quote.warnings)
                          Text(
                            '\u2022 $w',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.brandOliveHeading,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],

                // Promo code section (`275:4698`)
                const Text(
                  'Promo code',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                if (quote.couponCode != null && quote.couponCode!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successBannerBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Code applied: ${quote.couponCode}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.actionPrimary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _applyingPromo ? null : _removePromo,
                          child: const Text(
                            'Remove',
                            style: TextStyle(
                              color: AppColors.textDangerAccessible,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F2F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            controller: _promoCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'Enter promo code',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: _applyingPromo ? null : _applyPromo,
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: AppColors.actionPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Apply',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                if (quote.couponHint != null &&
                    quote.couponHint!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    quote.couponHint!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.brandOliveHeading,
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                if (_placeOrderError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          "Order couldn't be placed",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFC62828),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _placeOrderError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFC62828),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Payment method (saved cards / wallets pending client Q7 / G4)
                const Text(
                  'Payment method',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                _SpeedTile(
                  title: 'Cash on delivery / Pay at pickup',
                  subtitle: 'Pay when you receive your order',
                  selected: _paymentMethod == 'cod',
                  onTap: () => setState(() => _paymentMethod = 'cod'),
                ),
                const SizedBox(height: 8),
                _SpeedTile(
                  title: 'Card payment',
                  subtitle: 'Secure hosted payment page',
                  selected: _paymentMethod == 'card',
                  onTap: () => setState(() => _paymentMethod = 'card'),
                ),
                const SizedBox(height: 18),

                const Text(
                  'Order summary',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    children: [
                      _SummaryRow('Subtotal', quote.totals.subtotal),
                      _SummaryRow('Estimated tax', quote.totals.tax),
                      _SummaryRow('Delivery fee', quote.totals.deliveryFee),
                      _SummaryRow('Service fee', quote.totals.serviceFee),
                      if (quote.totals.smallOrderFee > 0)
                        _SummaryRow(
                          'Small order fee',
                          quote.totals.smallOrderFee,
                        ),
                      if (quote.totals.discount > 0)
                        _SummaryRow(
                          'Promo discount',
                          -quote.totals.discount,
                          isDiscount: true,
                        ),
                      const Divider(height: 20),
                      _SummaryRow(
                        'Estimated total',
                        quote.totals.total,
                        isBold: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),
                const Text(
                  'This is an estimate. Final charge may vary by item weight and substitutions.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.labelVibrantSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: quote.canPlaceOrder && !_placingOrder
                        ? _placeOrder
                        : null,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.actionPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: _placingOrder
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Placing your order...',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            _placeOrderError != null
                                ? 'Try again \u2022 \$${quote.totals.total.toStringAsFixed(2)}'
                                : 'Place order \u2022 \$${quote.totals.total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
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
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.actionPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.labelPrimary,
          ),
        ),
      ),
    );
  }
}

class _SpeedTile extends StatelessWidget {
  const _SpeedTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.actionPrimary : AppColors.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.labelPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.labelVibrantSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: selected ? AppColors.actionPrimary : AppColors.gray2,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(
    this.label,
    this.amount, {
    this.isBold = false,
    this.isDiscount = false,
  });

  final String label;
  final double amount;
  final bool isBold;
  final bool isDiscount;

  @override
  Widget build(BuildContext context) {
    final text = amount < 0
        ? '-\$${amount.abs().toStringAsFixed(2)}'
        : '\$${amount.toStringAsFixed(2)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 15 : 13,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
              color: isDiscount
                  ? AppColors.actionPrimary
                  : AppColors.labelPrimary,
            ),
          ),
          Text(
            text,
            style: TextStyle(
              fontSize: isBold ? 16 : 13,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: isDiscount
                  ? AppColors.actionPrimary
                  : AppColors.labelPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
