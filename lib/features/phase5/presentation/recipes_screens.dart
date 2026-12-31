import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../phase7/data/phase7_repository.dart';
import '../../phase7/presentation/providers/cart_controller.dart';
import '../data/models/phase5_models.dart';
import 'providers/phase5_providers.dart';

/// Shared yellow-to-white gradient shell used across RecipeFlow (`420:8461`).
class _RecipeScaffold extends StatelessWidget {
  const _RecipeScaffold({required this.title, required this.body});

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
            stops: [0.0, 0.2, 0.3],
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

/// Recipes listing screen matching Figma `420:8461` (`Recipes`).
/// Live Railway currently returns `total: 0` (**G23**), so empty state renders cleanly.
class RecipesListScreen extends ConsumerStatefulWidget {
  const RecipesListScreen({super.key});

  @override
  ConsumerState<RecipesListScreen> createState() => _RecipesListScreenState();
}

class _RecipesListScreenState extends ConsumerState<RecipesListScreen> {
  String _selectedTag = 'All';

  @override
  Widget build(BuildContext context) {
    final recipesAsync = ref.watch(recipesListProvider);

    return _RecipeScaffold(
      title: 'Recipes',
      body: recipesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Could not load recipes',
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
                onPressed: () => ref.invalidate(recipesListProvider),
                child: const Text(
                  'Retry',
                  style: TextStyle(color: AppColors.actionPrimary),
                ),
              ),
            ],
          ),
        ),
        data: (recipes) {
          final tags = <String>{'All'};
          for (final r in recipes) {
            tags.addAll(r.tags);
          }
          final filtered = _selectedTag == 'All'
              ? recipes
              : recipes.where((r) => r.tags.contains(_selectedTag)).toList();

          if (recipes.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      size: 48,
                      color: AppColors.gray2,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No recipes published yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Check back soon for curated meals matched to ingredients at your store.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySecondary,
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.actionPrimary,
            onRefresh: () async {
              ref.invalidate(recipesListProvider);
              await ref.read(recipesListProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                if (tags.length > 1) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in tags)
                        GestureDetector(
                          onTap: () => setState(() => _selectedTag = tag),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedTag == tag
                                  ? AppColors.actionPrimary
                                  : AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                              border: Border.all(
                                color: _selectedTag == tag
                                    ? AppColors.actionPrimary
                                    : AppColors.cardBorder,
                              ),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _selectedTag == tag
                                    ? Colors.white
                                    : AppColors.labelPrimary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 196,
                  ),
                  itemBuilder: (context, index) {
                    final r = filtered[index];
                    final metaParts = <String>[
                      if (r.totalMinutes != null) '${r.totalMinutes} min',
                      if (r.servings != null) '${r.servings} servings',
                    ];
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.push('/recipes/${r.slug}'),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AspectRatio(
                              aspectRatio: 1.4,
                              child: r.image != null && r.image!.isNotEmpty
                                  ? Image.network(
                                      r.image!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          _recipePlaceholder(),
                                    )
                                  : _recipePlaceholder(),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.labelPrimary,
                                    ),
                                  ),
                                  if (metaParts.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      metaParts.join(' \u00B7 '),
                                      style: const TextStyle(
                                        fontSize: 11,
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
                    );
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Ingredients are matched to products available at your store.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.labelVibrantSecondary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _recipePlaceholder() {
    return Container(
      color: AppColors.fillVibrantTertiary,
      child: const Center(
        child: Icon(
          Icons.restaurant_menu_outlined,
          size: 30,
          color: AppColors.gray2,
        ),
      ),
    );
  }
}

/// Recipe Detail screen matching Figma `420:8461` (`Recipe Detail`).
class RecipeDetailScreen extends ConsumerStatefulWidget {
  const RecipeDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends ConsumerState<RecipeDetailScreen> {
  int? _servings;

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(recipeDetailProvider(widget.slug));

    return _RecipeScaffold(
      title: 'Recipe Detail',
      body: detailAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Could not load recipe: $err',
              textAlign: TextAlign.center,
              style: AppTypography.errorCaption,
            ),
          ),
        ),
        data: (recipe) {
          final servings = _servings ?? recipe.servings ?? 4;
          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 1.5,
                    child: recipe.image != null && recipe.image!.isNotEmpty
                        ? Image.network(
                            recipe.image!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: AppColors.fillVibrantTertiary,
                              child: const Icon(
                                Icons.restaurant_menu_outlined,
                                size: 42,
                                color: AppColors.gray2,
                              ),
                            ),
                          )
                        : Container(
                            color: AppColors.fillVibrantTertiary,
                            child: const Icon(
                              Icons.restaurant_menu_outlined,
                              size: 42,
                              color: AppColors.gray2,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  recipe.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.labelPrimary,
                  ),
                ),
                if (recipe.description != null &&
                    recipe.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    recipe.description!.trim(),
                    style: AppTypography.bodySecondary,
                  ),
                ],
                const SizedBox(height: 14),
                if (recipe.totalMinutes != null) ...[
                  _InfoRow(
                    label: 'Total time',
                    value: '${recipe.totalMinutes} min',
                  ),
                  const SizedBox(height: 8),
                ],
                if (recipe.servings != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Servings',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: servings > 1
                              ? () => setState(() => _servings = servings - 1)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '$servings',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              setState(() => _servings = servings + 1),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  'Ingredients (${recipe.ingredients.length})',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                for (final ing in recipe.ingredients)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.fillVibrantTertiary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.shopping_basket_outlined,
                            size: 18,
                            color: AppColors.gray2,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ing.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                              if (ing.quantityLabel != null)
                                Text(
                                  ing.quantityLabel!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.labelVibrantSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (ing.price != null)
                          Text(
                            '\$${ing.price!.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                      ],
                    ),
                  ),
                if (recipe.steps.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Steps',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.labelPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < recipe.steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.successBannerBg,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.actionPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              recipe.steps[i],
                              style: AppTypography.bodySecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => context.push(
                      '/recipes/select-ingredients',
                      extra: recipe,
                    ),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.actionPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: const Text(
                      'Add Ingredients to Cart',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Select Ingredients screen matching Figma `420:8461` (`Select Ingredients`).
class RecipeSelectIngredientsScreen extends ConsumerStatefulWidget {
  const RecipeSelectIngredientsScreen({super.key, required this.recipe});

  final RecipeModel recipe;

  @override
  ConsumerState<RecipeSelectIngredientsScreen> createState() =>
      _RecipeSelectIngredientsScreenState();
}

class _RecipeSelectIngredientsScreenState
    extends ConsumerState<RecipeSelectIngredientsScreen> {
  late final Set<int> _selectedIds;
  final Map<int, RecipeIngredientModel> _substitutes = {};

  @override
  void initState() {
    super.initState();
    _selectedIds = {
      for (final ing in widget.recipe.ingredients)
        if (ing.inStock) ing.id,
    };
  }

  double get _selectedTotal {
    double total = 0;
    for (final ing in widget.recipe.ingredients) {
      final chosen = _substitutes[ing.id];
      if (chosen != null) {
        total += chosen.price ?? 0;
      } else if (_selectedIds.contains(ing.id)) {
        total += ing.price ?? 0;
      }
    }
    return total;
  }

  int get _selectedCount => widget.recipe.ingredients
      .where((i) => _selectedIds.contains(i.id) || _substitutes.containsKey(i.id))
      .length;

  Future<void> _openSubstitute(RecipeIngredientModel ing) async {
    final result = await context.push<RecipeIngredientModel?>(
      '/recipes/substitute',
      extra: ing,
    );
    if (!mounted) return;
    setState(() {
      if (result == null) {
        _substitutes.remove(ing.id);
        _selectedIds.remove(ing.id);
      } else {
        _substitutes[ing.id] = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _RecipeScaffold(
      title: 'Select Ingredients',
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEBF3FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: Color(0xFF1D4ED8),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Deselect items you already have at home.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final ing in widget.recipe.ingredients) ...[
                  _IngredientCheckRow(
                    ingredient: ing,
                    substitute: _substitutes[ing.id],
                    selected: _selectedIds.contains(ing.id),
                    onToggle: ing.inStock
                        ? () => setState(() {
                            if (_selectedIds.contains(ing.id)) {
                              _selectedIds.remove(ing.id);
                            } else {
                              _selectedIds.add(ing.id);
                            }
                          })
                        : null,
                    onSubstitute: () => _openSubstitute(ing),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _selectedCount == 0
                      ? null
                      : () async {
                          final isAuth = ref
                              .read(authControllerProvider)
                              .isAuthenticated;
                          if (!isAuth) {
                            context.push('/welcome');
                            return;
                          }
                          try {
                            final storeId = await ref.read(
                              effectiveStoreIdProvider.future,
                            );
                            await ref
                                .read(phase7RepositoryProvider)
                                .addRecipeToCart(
                                  recipeId: widget.recipe.id,
                                  storeId: storeId,
                                );
                            await ref
                                .read(cartControllerProvider.notifier)
                                .refresh();
                            if (!context.mounted) return;
                            final messenger = ScaffoldMessenger.of(context);
                            final router = GoRouter.of(context);
                            messenger
                              ..clearSnackBars()
                              ..showSnackBar(
                                SnackBar(
                                  duration: const Duration(seconds: 3),
                                  persist: false,
                                  behavior: SnackBarBehavior.floating,
                                  content: const Text(
                                    'Recipe ingredients added to cart.',
                                  ),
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
                          } on ApiException catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(e.message),
                                backgroundColor: AppColors.textDangerAccessible,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.actionPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: Text(
                    'Add $_selectedCount Ingredients \u2022 \$${_selectedTotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Substitute Ingredient screen matching Figma `420:8461` (`Substitute Ingredient`).
class RecipeSubstituteScreen extends StatefulWidget {
  const RecipeSubstituteScreen({super.key, required this.ingredient});

  final RecipeIngredientModel ingredient;

  @override
  State<RecipeSubstituteScreen> createState() => _RecipeSubstituteScreenState();
}

class _RecipeSubstituteScreenState extends State<RecipeSubstituteScreen> {
  int? _selectedSubId; // null => skip ingredient

  @override
  void initState() {
    super.initState();
    if (widget.ingredient.substitutes.isNotEmpty) {
      _selectedSubId = widget.ingredient.substitutes.first.id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final subs = widget.ingredient.substitutes;
    return _RecipeScaffold(
      title: 'Substitute Ingredient',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFDECEC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${widget.ingredient.name} is out of stock at your store.',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFC62828),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (subs.isNotEmpty) ...[
              const Text(
                'Suggested substitutes',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 8),
              for (final s in subs)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedSubId == s.id
                          ? AppColors.actionPrimary
                          : AppColors.cardBorder,
                      width: _selectedSubId == s.id ? 1.5 : 1,
                    ),
                  ),
                  child: ListTile(
                    onTap: () => setState(() => _selectedSubId = s.id),
                    title: Text(
                      s.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: s.price != null
                        ? Text('\$${s.price!.toStringAsFixed(2)}')
                        : null,
                    trailing: Icon(
                      _selectedSubId == s.id
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: _selectedSubId == s.id
                          ? AppColors.actionPrimary
                          : AppColors.gray2,
                    ),
                  ),
                ),
            ],
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _selectedSubId == null
                      ? AppColors.actionPrimary
                      : AppColors.cardBorder,
                ),
              ),
              child: ListTile(
                onTap: () => setState(() => _selectedSubId = null),
                title: const Text(
                  'Skip this ingredient',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Remove from recipe'),
                trailing: Icon(
                  _selectedSubId == null
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _selectedSubId == null
                      ? AppColors.actionPrimary
                      : AppColors.gray2,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  final chosen = _selectedSubId == null
                      ? null
                      : subs.firstWhere((e) => e.id == _selectedSubId);
                  context.pop(chosen);
                },
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: Text(
                  _selectedSubId == null ? 'Skip ingredient' : 'Use substitute',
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
        ),
      ),
    );
  }
}

class _IngredientCheckRow extends StatelessWidget {
  const _IngredientCheckRow({
    required this.ingredient,
    this.substitute,
    required this.selected,
    this.onToggle,
    required this.onSubstitute,
  });

  final RecipeIngredientModel ingredient;
  final RecipeIngredientModel? substitute;
  final bool selected;
  final VoidCallback? onToggle;
  final VoidCallback onSubstitute;

  @override
  Widget build(BuildContext context) {
    final outOfStock = !ingredient.inStock && substitute == null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  substitute != null
                      ? '${substitute!.name} (substitute)'
                      : ingredient.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: outOfStock
                        ? AppColors.labelVibrantSecondary
                        : AppColors.labelPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  outOfStock
                      ? 'Out of stock'
                      : [
                          if (ingredient.quantityLabel != null)
                            ingredient.quantityLabel!,
                          if ((substitute?.price ?? ingredient.price) != null)
                            '\$${(substitute?.price ?? ingredient.price)!.toStringAsFixed(2)}',
                        ].join(' \u00B7 '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.labelVibrantSecondary,
                  ),
                ),
                if (outOfStock) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEC),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: const Text(
                      'Unavailable',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC62828),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!ingredient.inStock)
            OutlinedButton(
              onPressed: onSubstitute,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.actionPrimary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              child: Text(
                substitute != null ? 'Change' : 'Substitute',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.actionPrimary,
                ),
              ),
            )
          else
            Checkbox(
              value: selected,
              activeColor: AppColors.actionPrimary,
              onChanged: onToggle == null ? null : (_) => onToggle!(),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.labelPrimary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.labelPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
