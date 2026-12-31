import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/widgets/auth_widgets.dart';
import '../../data/models/catalog_models.dart';
import '../providers/catalog_providers.dart';

/// Filters & Sort screen strictly matching Figma `245:4159`.
///
/// Wires backend-supported query parameters (`in_stock`, `on_sale`, `min_price`,
/// `max_price`, `category_id`, `sort`). Dietary & Brand chips shown in Figma
/// have no backend query params in `openapi.yaml` (logged in `PROJECT_DOC.md`).
class FiltersScreen extends ConsumerStatefulWidget {
  const FiltersScreen({super.key, required this.initial});

  final CatalogFilters initial;

  @override
  ConsumerState<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends ConsumerState<FiltersScreen> {
  late CatalogFilters _draft;

  static const _priceBands = [
    (r'$0–10', 0.0, 10.0),
    (r'$10–25', 10.0, 25.0),
    (r'$25–50', 25.0, 50.0),
    (r'$50+', 50.0, null),
  ];

  static const _sortOptions = [
    ('relevance', 'Relevance'),
    ('price_asc', 'Price: low to high'),
    ('price_desc', 'Price: high to low'),
    ('name', 'Name: A to Z'),
  ];

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Column(
          children: [
            // Header (`245:4159`)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.labelPrimary),
                  ),
                  const Expanded(
                    child: Text(
                      'Filters',
                      textAlign: TextAlign.center,
                      style: AppTypography.compactTitle,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _draft = const CatalogFilters()),
                    child: Text(
                      'Clear all${_draft.activeCount > 0 ? ' (${_draft.activeCount})' : ''}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.actionPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  const _FilterHeading('Availability'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Chip(
                        label: 'In stock',
                        selected: _draft.inStock,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            inStock: !_draft.inStock,
                          ),
                        ),
                      ),
                      _Chip(
                        label: 'On sale',
                        selected: _draft.onSale,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            onSale: !_draft.onSale,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  const _FilterHeading('Price'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final band in _priceBands)
                        _Chip(
                          label: band.$1,
                          selected: _draft.selectedPriceBand == band.$1,
                          onTap: () => setState(() {
                            if (_draft.selectedPriceBand == band.$1) {
                              _draft = _draft.copyWith(clearPrice: true);
                            } else {
                              _draft = _draft.copyWith(
                                minPrice: band.$2,
                                maxPrice: band.$3,
                                selectedPriceBand: band.$1,
                              );
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  categoriesAsync.maybeWhen(
                    data: (cats) => cats.isEmpty
                        ? const SizedBox.shrink()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _FilterHeading('Category'),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final c in cats)
                                    _Chip(
                                      label: c.name,
                                      selected: _draft.categoryId == c.id,
                                      onTap: () => setState(() {
                                        if (_draft.categoryId == c.id) {
                                          _draft = _draft.copyWith(
                                            clearCategory: true,
                                          );
                                        } else {
                                          _draft = _draft.copyWith(
                                            categoryId: c.id,
                                          );
                                        }
                                      }),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                    orElse: () => const SizedBox.shrink(),
                  ),

                  const _FilterHeading('Sort'),
                  const SizedBox(height: 6),
                  for (final opt in _sortOptions)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        _draft.sort == opt.$1
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: _draft.sort == opt.$1
                            ? AppColors.actionPrimary
                            : AppColors.gray2,
                      ),
                      title: Text(
                        opt.$2,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      onTap: () => setState(
                        () => _draft = _draft.copyWith(sort: opt.$1),
                      ),
                    ),
                ],
              ),
            ),

            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: AuthPrimaryButton(
                  label: 'Apply filters',
                  onPressed: () => Navigator.of(context).pop(_draft),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterHeading extends StatelessWidget {
  const _FilterHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.labelPrimary,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.labelPrimary,
          ),
        ),
      ),
    );
  }
}
