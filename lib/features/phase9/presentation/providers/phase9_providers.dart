import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/phase9_models.dart';
import '../../data/phase9_repository.dart';

class FavoritesController extends AsyncNotifier<List<FavoriteItemModel>> {
  @override
  Future<List<FavoriteItemModel>> build() async {
    final isAuth = ref.watch(authControllerProvider).isAuthenticated;
    if (!isAuth) return const [];
    return ref.watch(phase9RepositoryProvider).listFavorites();
  }

  bool isFavorited(String itemType, int itemId) {
    final list = state.asData?.value ?? const [];
    return list.any((f) => f.itemType == itemType && f.itemId == itemId);
  }

  Future<bool> toggle({required String itemType, required int itemId}) async {
    final currentlySaved = isFavorited(itemType, itemId);
    final repo = ref.read(phase9RepositoryProvider);
    if (currentlySaved) {
      await repo.removeFavorite(itemType: itemType, itemId: itemId);
    } else {
      await repo.addFavorite(itemType: itemType, itemId: itemId);
    }
    state = await AsyncValue.guard(repo.listFavorites);
    return !currentlySaved;
  }

  Future<void> refresh() async {
    final isAuth = ref.read(authControllerProvider).isAuthenticated;
    if (!isAuth) {
      state = const AsyncValue.data([]);
      return;
    }
    state = await AsyncValue.guard(
      () => ref.read(phase9RepositoryProvider).listFavorites(),
    );
  }
}

final favoritesControllerProvider =
    AsyncNotifierProvider<FavoritesController, List<FavoriteItemModel>>(
      FavoritesController.new,
    );

final recentlyViewedProvider =
    FutureProvider.autoDispose<List<RecentlyViewedItemModel>>((ref) async {
      final isAuth = ref.watch(authControllerProvider).isAuthenticated;
      if (!isAuth) return const [];
      return ref.watch(phase9RepositoryProvider).listRecentlyViewed();
    });

final stockAlertsProvider = FutureProvider.autoDispose<List<StockAlertModel>>((
  ref,
) async {
  final isAuth = ref.watch(authControllerProvider).isAuthenticated;
  if (!isAuth) return const [];
  return ref.watch(phase9RepositoryProvider).listStockAlerts();
});

final shoppingListsProvider =
    FutureProvider.autoDispose<List<ShoppingListModel>>((ref) async {
      final isAuth = ref.watch(authControllerProvider).isAuthenticated;
      if (!isAuth) return const [];
      return ref.watch(phase9RepositoryProvider).listShoppingLists();
    });

final shoppingListDetailProvider =
    FutureProvider.autoDispose.family<ShoppingListModel, int>((
      ref,
      listId,
    ) async {
      return ref.watch(phase9RepositoryProvider).getShoppingList(listId);
    });
