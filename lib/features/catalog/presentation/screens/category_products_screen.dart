import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/catalog_repository.dart';
import '../../data/models/catalog_models.dart';
import '../providers/catalog_providers.dart';
import '../widgets/product_card.dart';
import 'filters_screen.dart';
import 'product_detail_sheet.dart';

/// Category Products listing screen strictly matching Figma `245:4238`.
class CategoryProductsScreen extends ConsumerStatefulWidget {
  const CategoryProductsScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
  });

  final int categoryId;
  final String categoryName;

  @override
  ConsumerState<CategoryProductsScreen> createState() =>
      _CategoryProductsScreenState();
}

class _CategoryProductsScreenState
    extends ConsumerState<CategoryProductsScreen> {
  CatalogFilters _filters = const CatalogFilters();
  List<ProductItemModel>? _items;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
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
      final list = await ref
          .read(catalogRepositoryProvider)
          .getCategoryProducts(
            categoryId: widget.categoryId,
            storeId: storeId,
            filters: _filters,
          );
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openFilters() async {
    final updated = await Navigator.of(context).push<CatalogFilters>(
      MaterialPageRoute(builder: (_) => FiltersScreen(initial: _filters)),
    );
    if (updated != null && mounted) {
      setState(() => _filters = updated);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items ?? const [];

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.34],
            colors: [AppColors.tileAccentYellow, AppColors.surfaceWhite],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header + Filter button (`245:4238`)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 12, 4),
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
                        widget.categoryName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _openFilters,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _filters.activeCount > 0
                              ? AppColors.actionPrimary
                              : AppColors.surfaceWhite,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Icon(
                          Icons.tune,
                          size: 20,
                          color: _filters.activeCount > 0
                              ? Colors.white
                              : AppColors.labelPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Home / Categories / ${widget.categoryName}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.labelSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Quick filter chips (`In stock`, `On sale`)
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _QuickChip(
                      label: 'All',
                      selected: !_filters.inStock && !_filters.onSale,
                      onTap: () {
                        setState(
                          () => _filters = _filters.copyWith(
                            inStock: false,
                            onSale: false,
                          ),
                        );
                        _load();
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickChip(
                      label: 'In stock',
                      selected: _filters.inStock,
                      onTap: () {
                        setState(
                          () => _filters = _filters.copyWith(
                            inStock: !_filters.inStock,
                          ),
                        );
                        _load();
                      },
                    ),
                    const SizedBox(width: 8),
                    _QuickChip(
                      label: 'On sale',
                      selected: _filters.onSale,
                      onTap: () {
                        setState(
                          () => _filters = _filters.copyWith(
                            onSale: !_filters.onSale,
                          ),
                        );
                        _load();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.actionPrimary,
                        ),
                      )
                    : _error != null
                    ? Center(
                        child: Text(_error!, style: AppTypography.errorCaption),
                      )
                    : items.isEmpty
                    ? const Center(
                        child: Text(
                          'No products found in this category.',
                          style: AppTypography.bodySecondary,
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: items.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              mainAxisExtent: 268,
                            ),
                        itemBuilder: (context, i) => ProductCard(
                          item: items[i],
                          showFullAddButton: true,
                          onTap: () => showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => ProductDetailSheet(item: items[i]),
                          ),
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

class _QuickChip extends StatelessWidget {
  const _QuickChip({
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
