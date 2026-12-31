import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../phase7/presentation/providers/cart_controller.dart';
import '../../../stores/presentation/providers/stores_providers.dart';
import '../../data/catalog_repository.dart';
import '../../data/models/catalog_models.dart';

/// Active fulfillment mode toggle (`delivery` | `pickup`) on Home (`5:11939`).
class FulfillmentModeNotifier extends Notifier<String> {
  @override
  String build() => 'delivery';

  void setMode(String mode) {
    if (mode == 'delivery' || mode == 'pickup') {
      state = mode;
    }
  }
}

final fulfillmentModeProvider =
    NotifierProvider<FulfillmentModeNotifier, String>(
      FulfillmentModeNotifier.new,
    );

/// Resolves the active store ID for catalog/home/cart requests:
/// 1. Explicitly selected store (`selectedStoreProvider`)
/// 2. Active backend cart's `store_id` (prevents `CART_STORE_MISMATCH` after app restart)
/// 3. First store in unfiltered `allStoresProvider` (never hijacked by Store Locator search)
final effectiveStoreIdProvider = FutureProvider<int?>((ref) async {
  final selected = ref.watch(selectedStoreProvider);
  if (selected != null) return selected.id;

  final isAuth = ref.watch(authControllerProvider).isAuthenticated;
  if (isAuth) {
    final cart = ref.watch(cartControllerProvider).asData?.value;
    if (cart != null && !cart.isEmpty && cart.storeId != null) {
      return cart.storeId;
    }
  }

  final stores = await ref.watch(allStoresProvider.future);
  if (stores.isEmpty) return null;
  return stores.first.id;
});

/// Loads `GET /home?store_id=<id>&mode=<delivery|pickup>`.
final homePayloadProvider = FutureProvider<HomePayloadModel>((ref) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  if (storeId == null) return const HomePayloadModel();
  final mode = ref.watch(fulfillmentModeProvider);
  return ref
      .watch(catalogRepositoryProvider)
      .getHome(storeId: storeId, mode: mode);
});

/// Loads `GET /categories?store_id=<id>`.
final categoriesProvider = FutureProvider<List<CategoryModel>>((ref) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  if (storeId == null) return const [];
  return ref.watch(catalogRepositoryProvider).getCategories(storeId: storeId);
});

/// Current catalog/search filters (`245:4159`).
class CatalogFiltersNotifier extends Notifier<CatalogFilters> {
  @override
  CatalogFilters build() => const CatalogFilters();

  void update(CatalogFilters filters) => state = filters;
  void reset() => state = const CatalogFilters();
}

final catalogFiltersProvider =
    NotifierProvider<CatalogFiltersNotifier, CatalogFilters>(
      CatalogFiltersNotifier.new,
    );

/// Loads `GET /search/popular?store_id=<id>`.
final popularSearchesProvider = FutureProvider<List<String>>((ref) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  return ref
      .watch(catalogRepositoryProvider)
      .getPopularSearches(storeId: storeId);
});

/// Loads `GET /search/history` only when signed in (`BearerAuth`).
final searchHistoryProvider = FutureProvider<List<String>>((ref) async {
  final isAuth = ref.watch(authControllerProvider).isAuthenticated;
  if (!isAuth) return const [];
  return ref.watch(catalogRepositoryProvider).getSearchHistory();
});

/// Loads `GET /products/{id}?store_id=<id>`.
final productDetailProvider =
    FutureProvider.family<ProductItemModel, int>((ref, productId) async {
      final storeId = await ref.watch(effectiveStoreIdProvider.future);
      if (storeId == null) {
        throw Exception('No active store selected.');
      }
      return ref
          .watch(catalogRepositoryProvider)
          .getProduct(productId: productId, storeId: storeId);
    });
