import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../phase7/presentation/providers/cart_controller.dart';
import '../data/models/phase5_models.dart';

/// Kitchen item customization screen strictly matching Figma `251:4256`
/// (`Customize your bowl`). Renders only real `option_groups` and
/// `protein_options` returned by `GET /kitchen-menu`.
class KitchenCustomizeScreen extends ConsumerStatefulWidget {
  const KitchenCustomizeScreen({
    super.key,
    required this.item,
    this.globalProteins = const [],
  });

  final KitchenMenuItemModel item;
  final List<MenuOptionItemModel> globalProteins;

  @override
  ConsumerState<KitchenCustomizeScreen> createState() =>
      _KitchenCustomizeScreenState();
}

class _KitchenCustomizeScreenState
    extends ConsumerState<KitchenCustomizeScreen> {
  final Set<int> _selectedProteinIds = {};
  final Map<int, Set<int>> _selectedGroupOptionIds = {};
  final TextEditingController _notesCtrl = TextEditingController();

  List<MenuOptionItemModel> get _effectiveProteins {
    if (widget.item.proteinOptions.isNotEmpty) {
      return widget.item.proteinOptions;
    }
    if (widget.item.allowsExtraProtein && widget.globalProteins.isNotEmpty) {
      return widget.globalProteins;
    }
    return const [];
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _extrasTotal {
    double sum = 0;
    for (final p in _effectiveProteins) {
      if (_selectedProteinIds.contains(p.id)) sum += p.priceDelta;
    }
    for (final g in widget.item.optionGroups) {
      final chosen = _selectedGroupOptionIds[g.id] ?? const <int>{};
      for (final opt in g.options) {
        if (chosen.contains(opt.id)) sum += opt.priceDelta;
      }
    }
    return sum;
  }

  double get _totalPrice => widget.item.price + _extrasTotal;

  String get _priceBreakdown {
    final parts = <String>['Base \$${widget.item.price.toStringAsFixed(2)}'];
    for (final p in _effectiveProteins) {
      if (_selectedProteinIds.contains(p.id) && p.priceDelta > 0) {
        parts.add('${p.name} \$${p.priceDelta.toStringAsFixed(2)}');
      }
    }
    for (final g in widget.item.optionGroups) {
      final chosen = _selectedGroupOptionIds[g.id] ?? const <int>{};
      for (final opt in g.options) {
        if (chosen.contains(opt.id) && opt.priceDelta > 0) {
          parts.add('${opt.name} \$${opt.priceDelta.toStringAsFixed(2)}');
        }
      }
    }
    return parts.join(' + ');
  }

  String? _validationError() {
    final proteins = _effectiveProteins;
    if (proteins.isNotEmpty &&
        _selectedProteinIds.length < widget.item.minProteins) {
      return 'Please select at least ${widget.item.minProteins} protein option(s).';
    }
    for (final g in widget.item.optionGroups) {
      if (g.isRequired &&
          (_selectedGroupOptionIds[g.id] == null ||
              _selectedGroupOptionIds[g.id]!.isEmpty)) {
        return 'Please complete "${g.name}".';
      }
    }
    return null;
  }

  Future<void> _onAddToCart() async {
    final error = _validationError();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
      return;
    }
    final isAuth = ref.read(authControllerProvider).isAuthenticated;
    if (!isAuth) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to add items to your cart.')),
      );
      context.push('/welcome');
      return;
    }
    try {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null) return;
      final optionIds = _selectedGroupOptionIds.values
          .expand((s) => s)
          .toList();
      await ref
          .read(cartControllerProvider.notifier)
          .addItem(
            storeId: storeId,
            menuItemId: widget.item.id,
            quantity: 1,
            proteinIds: _selectedProteinIds.toList(),
            selectedOptionIds: optionIds,
          );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final router = GoRouter.of(context);
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            content: Text('Added ${widget.item.name} to cart.'),
            action: SnackBarAction(
              label: 'View cart',
              textColor: AppColors.tileAccentYellow,
              onPressed: () {
                messenger.hideCurrentSnackBar();
                router.push('/cart');
              },
            ),
          ),
        );
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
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
    final proteins = _effectiveProteins;
    final item = widget.item;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header (`Customize your bowl`)
            Container(
              color: AppColors.surfaceWhite,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => context.pop(),
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF2F2F7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back,
                        size: 18,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Customize item',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 36),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  // Item summary card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: item.image != null && item.image!.isNotEmpty
                                ? Image.network(
                                    item.image!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        _placeholderTile(),
                                  )
                                : _placeholderTile(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Base price \u00B7 \$${item.price.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.labelVibrantSecondary,
                                ),
                              ),
                              if (item.description != null &&
                                  item.description!.trim().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  item.description!.trim(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.labelVibrantSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Protein options (when backend supplies them)
                  if (proteins.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _ModifierGroupCard(
                      title: 'Choose a protein',
                      subtitle: item.maxProteins > 1
                          ? 'Choose up to ${item.maxProteins}'
                          : 'Select 1',
                      isRequired: item.minProteins > 0,
                      children: [
                        for (final p in proteins)
                          _OptionRow(
                            label: p.name,
                            priceDelta: p.priceDelta,
                            isMulti: item.maxProteins > 1,
                            selected: _selectedProteinIds.contains(p.id),
                            onTap: () => setState(() {
                              if (item.maxProteins > 1) {
                                if (_selectedProteinIds.contains(p.id)) {
                                  _selectedProteinIds.remove(p.id);
                                } else if (_selectedProteinIds.length <
                                    item.maxProteins) {
                                  _selectedProteinIds.add(p.id);
                                }
                              } else {
                                _selectedProteinIds
                                  ..clear()
                                  ..add(p.id);
                              }
                            }),
                          ),
                      ],
                    ),
                  ],

                  // Dynamic option_groups from GET /kitchen-menu
                  for (final group in item.optionGroups) ...[
                    const SizedBox(height: 12),
                    _ModifierGroupCard(
                      title: group.name,
                      subtitle: group.isMultiSelect
                          ? (group.maxSelect != null
                                ? 'Choose up to ${group.maxSelect}'
                                : 'Select any')
                          : 'Select 1',
                      isRequired: group.isRequired,
                      children: [
                        for (final opt in group.options)
                          _OptionRow(
                            label: opt.name,
                            priceDelta: opt.priceDelta,
                            isMulti: group.isMultiSelect,
                            selected:
                                _selectedGroupOptionIds[group.id]?.contains(
                                  opt.id,
                                ) ??
                                false,
                            onTap: () => setState(() {
                              final set = _selectedGroupOptionIds.putIfAbsent(
                                group.id,
                                () => <int>{},
                              );
                              if (group.isMultiSelect) {
                                if (set.contains(opt.id)) {
                                  set.remove(opt.id);
                                } else if (group.maxSelect == null ||
                                    set.length < group.maxSelect!) {
                                  set.add(opt.id);
                                }
                              } else {
                                set
                                  ..clear()
                                  ..add(opt.id);
                              }
                            }),
                          ),
                      ],
                    ),
                  ],

                  // Special instructions
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Special instructions',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F2F7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: TextField(
                            controller: _notesCtrl,
                            maxLines: 2,
                            minLines: 1,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.labelPrimary,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Add a note for the kitchen (optional)',
                              hintStyle: TextStyle(
                                fontSize: 14,
                                color: AppColors.labelVibrantSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Pinned bottom bar with live price formula + CTA
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                border: Border(
                  top: BorderSide(color: AppColors.cardBorder),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _priceBreakdown,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _onAddToCart,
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
                            'Add to cart \u2022 \$${_totalPrice.toStringAsFixed(2)}',
                            style: const TextStyle(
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
        ),
      ),
    );
  }

  Widget _placeholderTile() {
    return Container(
      color: const Color(0xFFF5DFC3),
      child: const Icon(
        Icons.restaurant_outlined,
        size: 24,
        color: AppColors.brandOliveHeading,
      ),
    );
  }
}

class _ModifierGroupCard extends StatelessWidget {
  const _ModifierGroupCard({
    required this.title,
    required this.subtitle,
    required this.isRequired,
    required this.children,
  });

  final String title;
  final String subtitle;
  final bool isRequired;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: isRequired
                      ? const Color(0xFFFDECEC)
                      : const Color(0xFFE6F4EA),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(
                  isRequired ? 'Required' : 'Optional',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isRequired
                        ? const Color(0xFFC62828)
                        : AppColors.actionPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.labelVibrantSecondary,
            ),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0xFFEDEDED)),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.priceDelta,
    required this.isMulti,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double priceDelta;
  final bool isMulti;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final priceLabel = priceDelta > 0
        ? '+\$${priceDelta.toStringAsFixed(2)}'
        : 'Included';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Icon(
              isMulti
                  ? (selected ? Icons.check_box : Icons.check_box_outline_blank)
                  : (selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked),
              size: 22,
              color: selected ? AppColors.actionPrimary : AppColors.gray2,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.labelPrimary,
                ),
              ),
            ),
            Text(
              priceLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: priceDelta > 0
                    ? AppColors.actionPrimary
                    : AppColors.labelVibrantSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
