import 'dart:async';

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

/// Unified Search experience matching Figma `5:12334` (idle/history/popular),
/// `5:12455` (live suggestions), `242:4032` (results grid), and `244:4225`
/// (no-results + recommended categories & popular items).
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialType = 'all'});

  final String initialType;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;

  CatalogFilters _filters = const CatalogFilters();
  List<SearchSuggestionModel> _suggestions = const [];
  List<ProductItemModel> _results = const [];
  String? _submittedQuery;
  bool _isSearching = false;
  bool _isTyping = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    setState(() {
      _isTyping = trimmed.isNotEmpty;
      if (trimmed.isEmpty) {
        _suggestions = const [];
        _submittedQuery = null;
        _results = const [];
        _error = null;
      }
    });

    if (trimmed.length < 2) return;
    _debounce = Timer(const Duration(milliseconds: 280), () async {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null || !mounted) return;
      final list = await ref
          .read(catalogRepositoryProvider)
          .suggest(storeId: storeId, query: trimmed);
      if (!mounted) return;
      setState(() => _suggestions = list);
    });
  }

  Future<void> _executeSearch(String raw) async {
    final query = raw.trim();
    if (query.length < 2) return;
    FocusScope.of(context).unfocus();
    _controller.text = query;

    setState(() {
      _submittedQuery = query;
      _isTyping = false;
      _isSearching = true;
      _error = null;
    });

    try {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null) {
        setState(() {
          _isSearching = false;
          _error = 'Please select a store first.';
        });
        return;
      }
      final res = await ref
          .read(catalogRepositoryProvider)
          .search(
            storeId: storeId,
            query: query,
            filters: _filters,
            type: widget.initialType,
          );
      if (!mounted) return;
      setState(() {
        _results = res.items;
        _isSearching = false;
      });
      ref.invalidate(searchHistoryProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _openFilters() async {
    final updated = await Navigator.of(context).push<CatalogFilters>(
      MaterialPageRoute(builder: (_) => FiltersScreen(initial: _filters)),
    );
    if (updated != null && mounted) {
      setState(() => _filters = updated);
      if (_submittedQuery != null) {
        _executeSearch(_submittedQuery!);
      }
    }
  }

  void _openProduct(ProductItemModel item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProductDetailSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(searchHistoryProvider);
    final popularAsync = ref.watch(popularSearchesProvider);
    final homeAsync = ref.watch(homePayloadProvider);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.36],
            colors: [AppColors.tileAccentYellow, AppColors.surfaceWhite],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Search top bar (`5:12334` / `5:12455` / `242:4032`)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => context.pop(),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.chevron_left,
                                  size: 24,
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _controller,
                                autofocus: true,
                                textInputAction: TextInputAction.search,
                                onChanged: _onChanged,
                                onSubmitted: _executeSearch,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: AppColors.labelPrimary,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  hintText: 'Search organic veggies, kitchen...',
                                  hintStyle: TextStyle(
                                    fontSize: 15,
                                    color: AppColors.labelVibrantSecondary,
                                  ),
                                ),
                              ),
                            ),
                            if (_controller.text.isNotEmpty)
                              InkWell(
                                onTap: () {
                                  _controller.clear();
                                  _onChanged('');
                                },
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.close,
                                    size: 18,
                                    color: AppColors.labelVibrantSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Circular barcode scanner button (`411:24403`)
                    InkWell(
                      onTap: () => context.push('/barcode-scanner'),
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner,
                          size: 20,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Circular filter button (`242:4032`)
                    InkWell(
                      onTap: _openFilters,
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        width: 42,
                        height: 42,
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

              Expanded(
                child: _isSearching
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.actionPrimary,
                        ),
                      )
                    : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: AppTypography.errorCaption,
                          ),
                        ),
                      )
                    : _submittedQuery != null
                    ? _buildResults(homeAsync)
                    : _isTyping && _suggestions.isNotEmpty
                    ? _buildSuggestions()
                    : _buildIdle(historyAsync, popularAsync, homeAsync),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _suggestions.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final s = _suggestions[i];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: const Icon(
            Icons.search,
            size: 20,
            color: AppColors.labelVibrantSecondary,
          ),
          title: Text(
            s.name,
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.labelPrimary,
            ),
          ),
          onTap: () => _executeSearch(s.name),
        );
      },
    );
  }

  Widget _buildIdle(
    AsyncValue<List<String>> historyAsync,
    AsyncValue<List<String>> popularAsync,
    AsyncValue<HomePayloadModel> homeAsync,
  ) {
    final history = historyAsync.asData?.value ?? const [];
    final popular = popularAsync.asData?.value ?? const [];
    final chips = history.isNotEmpty ? history : popular;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (chips.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                history.isNotEmpty ? 'Recent searches' : 'Popular searches',
                style: AppTypography.compactTitle,
              ),
              if (history.isNotEmpty)
                GestureDetector(
                  onTap: () async {
                    await ref
                        .read(catalogRepositoryProvider)
                        .clearSearchHistory();
                    ref.invalidate(searchHistoryProvider);
                  },
                  child: const Text(
                    'Clear all',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.actionPrimary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final term in chips.take(10))
                InkWell(
                  onTap: () => _executeSearch(term),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(
                      term,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],

        homeAsync.maybeWhen(
          data: (home) {
            final picks = home.popularProducts;
            if (picks.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Top picks for you',
                  style: AppTypography.compactTitle,
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: picks.length.clamp(0, 6),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 268,
                  ),
                  itemBuilder: (context, i) => ProductCard(
                    item: picks[i],
                    showFullAddButton: true,
                    onTap: () => _openProduct(picks[i]),
                  ),
                ),
              ],
            );
          },
          orElse: () => const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildResults(AsyncValue<HomePayloadModel> homeAsync) {
    if (_results.isEmpty) {
      // No-results state matching Figma `244:4225`
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            'No results for "$_submittedQuery"',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.labelPrimary,
            ),
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () {
              _controller.clear();
              _onChanged('');
            },
            child: const Text(
              'Clear search',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.actionPrimary,
              ),
            ),
          ),
          const SizedBox(height: 20),
          homeAsync.maybeWhen(
            data: (home) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (home.categories.isNotEmpty) ...[
                  const Text(
                    'Recommended categories',
                    style: AppTypography.compactTitle,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 84,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: home.categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, i) {
                        final cat = home.categories[i];
                        return GestureDetector(
                          onTap: () => context.push(
                            '/categories/${cat.id}',
                            extra: cat.name,
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceWhite,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.eco_outlined,
                                  color: AppColors.actionPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                cat.name,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (home.popularProducts.isNotEmpty) ...[
                  const Text(
                    'Popular items',
                    style: AppTypography.compactTitle,
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: home.popularProducts.length.clamp(0, 6),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 268,
                        ),
                    itemBuilder: (context, i) => ProductCard(
                      item: home.popularProducts[i],
                      showFullAddButton: true,
                      onTap: () => _openProduct(home.popularProducts[i]),
                    ),
                  ),
                ],
              ],
            ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      );
    }

    // Results grid matching Figma `242:4032`
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text(
          '${_results.length} results for "$_submittedQuery"',
          style: AppTypography.compactTitle,
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _results.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 268,
          ),
          itemBuilder: (context, i) => ProductCard(
            item: _results[i],
            showFullAddButton: true,
            onTap: () => _openProduct(_results[i]),
          ),
        ),
      ],
    );
  }
}
