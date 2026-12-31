import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../catalog/presentation/providers/catalog_providers.dart';
import '../../../stores/data/models/store_models.dart';
import '../../../stores/data/stores_repository.dart';
import '../../data/models/phase5_models.dart';
import '../../data/phase5_repository.dart';

/// Loads `GET /kitchen-menu?store_id=<id>`.
final kitchenMenuProvider = FutureProvider<KitchenMenuResponseModel>((
  ref,
) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  if (storeId == null) {
    return const KitchenMenuResponseModel(items: []);
  }
  return ref.watch(phase5RepositoryProvider).getKitchenMenu(storeId: storeId);
});

/// Loads `GET /kitchen-menu/categories?store_id=<id>`.
final kitchenCategoriesProvider = FutureProvider<List<KitchenCategoryModel>>((
  ref,
) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  if (storeId == null) return const [];
  return ref
      .watch(phase5RepositoryProvider)
      .getKitchenCategories(storeId: storeId);
});

/// Loads priced catering items (`price > 0`) from `GET /catering/products`.
final cateringProductsProvider = FutureProvider<List<CateringProductModel>>((
  ref,
) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  if (storeId == null) return const [];
  return ref
      .watch(phase5RepositoryProvider)
      .getCateringProducts(storeId: storeId);
});

/// Loads available catering slots for a given `YYYY-MM-DD` date.
final cateringSlotsProvider =
    FutureProvider.family<StoreSlotsResponseModel, String>((ref, date) async {
      final storeId = await ref.watch(effectiveStoreIdProvider.future);
      if (storeId == null) {
        return StoreSlotsResponseModel(
          date: date,
          slots: const [],
          closedReason: 'Select a store first to view catering slots.',
        );
      }
      return ref
          .watch(storesRepositoryProvider)
          .getCateringSlots(storeId: storeId, date: date);
    });

/// Loads published recipes from `GET /recipes?store_id=<id>`.
final recipesListProvider = FutureProvider<List<RecipeModel>>((ref) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  return ref.watch(phase5RepositoryProvider).listRecipes(storeId: storeId);
});

/// Loads recipe detail by slug from `GET /recipes/{slug}`.
final recipeDetailProvider = FutureProvider.family<RecipeModel, String>((
  ref,
  slug,
) {
  return ref.watch(phase5RepositoryProvider).getRecipeDetail(slug);
});
