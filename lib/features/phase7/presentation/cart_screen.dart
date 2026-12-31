import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../stores/presentation/providers/stores_providers.dart';
import '../data/models/phase7_models.dart';
import '../data/phase7_repository.dart';
import 'providers/cart_controller.dart';

/// Cart screen strictly matching Figma `5:14739` (`Cart - Items`,
/// `Cart - Empty State`, `Cart - Item State Exceptions`) and `251:4256`
/// (`Substitution preference`).
///
/// Per API v1.14.0 & user decisions:
/// - Guest cart doesn't exist (**G5**): prompts guests to sign in.
/// - `Saved for later` (**G8**) is omitted (no backend endpoint).
class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  int? _busyItemId;
  bool _busyPref = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  Future<void> _updateQty(CartItemModel item, double qty) async {
    setState(() => _busyItemId = item.id);
    try {
      await ref
          .read(cartControllerProvider.notifier)
          .updateQuantity(item.id, qty);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyItemId = null);
    }
  }

  Future<void> _setPref(String pref) async {
    setState(() => _busyPref = true);
    try {
      final storeId = ref.read(selectedStoreProvider)?.id;
      await ref
          .read(cartControllerProvider.notifier)
          .setSubstitutionPreference(preference: pref, storeId: storeId);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyPref = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuth = ref.watch(authControllerProvider).isAuthenticated;
    final cartAsync = ref.watch(cartControllerProvider);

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
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 12, 8),
                child: Row(
                  children: [
                    IconButton(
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
                    const Expanded(
                      child: Text(
                        'Cart',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                    if (isAuth &&
                        (cartAsync.asData?.value.isEmpty == false))
                      TextButton(
                        onPressed: () async {
                          try {
                            await ref
                                .read(cartControllerProvider.notifier)
                                .clear();
                          } on ApiException catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.message)),
                            );
                          }
                        },
                        child: const Text(
                          'Clear',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDangerAccessible,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),

              Expanded(
                child: !isAuth
                    ? _CenteredCartMessage(
                        icon: Icons.shopping_cart_outlined,
                        title: 'Sign in to view your cart',
                        subtitle:
                            'Guest checkout is not yet available. Sign in to save items and check out.',
                        buttonLabel: 'Sign in',
                        onTap: () => context.go('/welcome'),
                      )
                    : cartAsync.when(
                        loading: () => const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.actionPrimary,
                          ),
                        ),
                        error: (err, _) => _CenteredCartMessage(
                          icon: Icons.error_outline,
                          title: 'Could not load cart',
                          subtitle: err.toString(),
                          buttonLabel: 'Retry',
                          onTap: () => ref
                              .read(cartControllerProvider.notifier)
                              .refresh(),
                        ),
                        data: (cart) {
                          if (cart.isEmpty) {
                            return _CenteredCartMessage(
                              icon: Icons.shopping_cart_outlined,
                              title: 'Your cart is empty',
                              subtitle:
                                  'Browse our fresh products and add your favorites to get started.',
                              buttonLabel: 'Start shopping',
                              onTap: () => context.go('/home'),
                            );
                          }

                          return Column(
                            children: [
                              Expanded(
                                child: RefreshIndicator(
                                  color: AppColors.actionPrimary,
                                  onRefresh: () => ref
                                      .read(cartControllerProvider.notifier)
                                      .refresh(),
                                  child: ListView(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      6,
                                      16,
                                      20,
                                    ),
                                    children: [
                                      for (final item in cart.items) ...[
                                        _CartLineCard(
                                          item: item,
                                          isBusy: _busyItemId == item.id,
                                          onChanged: (q) => _updateQty(item, q),
                                        ),
                                        const SizedBox(height: 10),
                                      ],

                                      // Coupon savings / hint banner
                                      if (cart.totals.discount > 0) ...[
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          margin: const EdgeInsets.only(
                                            top: 4,
                                            bottom: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.successBannerBg,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            '${cart.couponCode ?? cart.totals.autoCoupon ?? 'Coupon'} applied \u2014 you saved \$${cart.totals.discount.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.actionPrimary,
                                            ),
                                          ),
                                        ),
                                      ] else if (cart.couponHint != null &&
                                          cart.couponHint!.isNotEmpty) ...[
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          margin: const EdgeInsets.only(
                                            top: 4,
                                            bottom: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFF8DB),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFF2DF8A),
                                            ),
                                          ),
                                          child: Text(
                                            cart.couponHint!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  AppColors.brandOliveHeading,
                                            ),
                                          ),
                                        ),
                                      ],

                                      // Substitution preference card (`251:4256`)
                                      Container(
                                        padding: const EdgeInsets.all(14),
                                        margin: const EdgeInsets.only(top: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceWhite,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: AppColors.cardBorder,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Substitution preference',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.labelPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            _PrefRadio(
                                              label: 'Allow best replacement',
                                              selected:
                                                  cart.substitutionPreference ==
                                                  'allow_all',
                                              enabled: !_busyPref,
                                              onTap: () =>
                                                  _setPref('allow_all'),
                                            ),
                                            _PrefRadio(
                                              label:
                                                  'Contact me before substituting',
                                              selected:
                                                  cart.substitutionPreference ==
                                                  'ask_me',
                                              enabled: !_busyPref,
                                              onTap: () => _setPref('ask_me'),
                                            ),
                                            _PrefRadio(
                                              label: 'Refund unavailable items',
                                              selected:
                                                  cart.substitutionPreference ==
                                                  'no_substitutions',
                                              enabled: !_busyPref,
                                              onTap: () => _setPref(
                                                'no_substitutions',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Bottom summary + Proceed to checkout
                              Container(
                                decoration: const BoxDecoration(
                                  color: AppColors.surfaceWhite,
                                  border: Border(
                                    top: BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                ),
                                child: SafeArea(
                                  top: false,
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      12,
                                      16,
                                      14,
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text(
                                              'Subtotal',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.labelPrimary,
                                              ),
                                            ),
                                            Text(
                                              '\$${cart.totals.subtotal.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.labelPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 50,
                                          child: ElevatedButton(
                                            onPressed: () => context.push(
                                              '/checkout/delivery',
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              elevation: 0,
                                              backgroundColor:
                                                  AppColors.actionPrimary,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadii.pill,
                                                    ),
                                              ),
                                            ),
                                            child: const Text(
                                              'Proceed to checkout',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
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

/// Store-Switch Preview & Confirm screen matching Figma `396:29992`.
class StoreSwitchReviewScreen extends ConsumerStatefulWidget {
  const StoreSwitchReviewScreen({
    super.key,
    required this.targetStoreId,
    required this.targetStoreName,
  });

  final int targetStoreId;
  final String targetStoreName;

  @override
  ConsumerState<StoreSwitchReviewScreen> createState() =>
      _StoreSwitchReviewScreenState();
}

class _StoreSwitchReviewScreenState
    extends ConsumerState<StoreSwitchReviewScreen> {
  late final Future<StoreSwitchPreviewModel> _previewFuture;
  bool _switching = false;

  @override
  void initState() {
    super.initState();
    _previewFuture = ref
        .read(phase7RepositoryProvider)
        .previewSwitchStore(widget.targetStoreId);
  }

  Future<void> _confirmSwitch() async {
    setState(() => _switching = true);
    try {
      await ref
          .read(cartControllerProvider.notifier)
          .switchStore(widget.targetStoreId);
      if (!mounted) return;
      context.pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _switching = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    }
  }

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
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(false),
                      icon: const Icon(
                        Icons.chevron_left,
                        size: 28,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Change Store',
                        textAlign: TextAlign.center,
                        style: TextStyle(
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
              Expanded(
                child: FutureBuilder<StoreSwitchPreviewModel>(
                  future: _previewFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.actionPrimary,
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            snapshot.error.toString(),
                            style: AppTypography.errorCaption,
                          ),
                        ),
                      );
                    }
                    final preview =
                        snapshot.data ?? const StoreSwitchPreviewModel();
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        Text(
                          'Review changes at ${widget.targetStoreName}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (preview.unavailableItems.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFDECEC),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Unavailable at new store',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFC62828),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                for (final u in preview.unavailableItems)
                                  Text(
                                    '\u2022 $u',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        if (preview.priceChanges.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8DB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF2DF8A),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Price updates',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.brandOliveHeading,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                for (final p in preview.priceChanges)
                                  Text(
                                    '\u2022 $p',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        if (preview.unavailableItems.isEmpty &&
                            preview.priceChanges.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.successBannerBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              preview.message?.isNotEmpty == true
                                  ? preview.message!
                                  : 'All items in your cart are available at ${widget.targetStoreName}.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.actionPrimary,
                              ),
                            ),
                          ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _switching ? null : _confirmSwitch,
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
                            child: _switching
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Confirm store change',
                                    style: TextStyle(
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
                            onPressed: () => context.pop(false),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.labelPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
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

class _CartLineCard extends StatelessWidget {
  const _CartLineCard({
    required this.item,
    required this.isBusy,
    required this.onChanged,
  });

  final CartItemModel item;
  final bool isBusy;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final qtyInt = item.quantity.round();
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '\$${item.unitPrice.toStringAsFixed(2)}'
                      '${item.previousPrice != null ? ' (was \$${item.previousPrice!.toStringAsFixed(2)})' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.labelVibrantSecondary,
                      ),
                    ),
                    if (item.selectedOptions.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.selectedOptions.map((o) => o.name).join(', '),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.actionPrimary,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: isBusy ? null : () => onChanged(item.quantity - 1),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.remove,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '$qtyInt',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: isBusy || item.limitReached
                          ? null
                          : () => onChanged(item.quantity + 1),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(Icons.add, size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.unavailable) ...[
            const SizedBox(height: 8),
            _InlineFlag(
              text: 'Currently unavailable \u2014 remove to continue.',
              isError: true,
            ),
          ] else if (item.stockReduced) ...[
            const SizedBox(height: 8),
            const _InlineFlag(
              text: 'Quantity reduced due to available stock.',
              isError: false,
            ),
          ],
          if (item.priceChanged) ...[
            const SizedBox(height: 8),
            const _InlineFlag(
              text: 'Price updated since you added this item.',
              isError: false,
            ),
          ],
          if (item.limitReached) ...[
            const SizedBox(height: 8),
            const _InlineFlag(
              text: 'Per-order quantity limit reached.',
              isError: false,
            ),
          ],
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

class _InlineFlag extends StatelessWidget {
  const _InlineFlag({required this.text, required this.isError});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFDECEC) : const Color(0xFFFFF8DB),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isError ? const Color(0xFFC62828) : AppColors.brandOliveHeading,
        ),
      ),
    );
  }
}

class _PrefRadio extends StatelessWidget {
  const _PrefRadio({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? AppColors.actionPrimary : AppColors.gray2,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.labelPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenteredCartMessage extends StatelessWidget {
  const _CenteredCartMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onTap,
  });

  final IconData icon;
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
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFF2F2F7),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: AppColors.gray2),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.labelPrimary,
              ),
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
