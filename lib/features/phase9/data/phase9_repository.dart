import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/phase9_models.dart';

/// Repository wrapping all 18 Phase 9 operations (11 paths) from `openapi.yaml`
/// v1.14.0 (all require `BearerAuth`):
/// - Favorites (4), Recently Viewed (2), Stock Alerts (3), Shopping Lists (9).
class Phase9Repository {
  Phase9Repository(this._dio);

  final Dio _dio;

  List<Map<String, dynamic>> _extractList(dynamic data) {
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    if (data is Map<String, dynamic>) {
      final nested =
          data['items'] ??
          data['favorites'] ??
          data['lists'] ??
          data['alerts'] ??
          data['data'];
      if (nested is List) {
        return nested.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }

  // ---- Favorites ----
  Future<List<FavoriteItemModel>> listFavorites() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiEndpoints.favorites);
      return _extractList(res.data?['data'])
          .map(FavoriteItemModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> addFavorite({
    required String itemType, // product | menu_item
    required int itemId,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.favorites,
        data: {'item_type': itemType, 'item_id': itemId},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> removeFavorite({
    required String itemType,
    required int itemId,
  }) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.favoriteItem(itemType, itemId),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<BulkAddToCartResult> addFavoritesToCart({
    required int storeId,
    List<int>? itemIds,
    bool replaceCart = false,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.favoritesAddToCart,
        data: {
          'store_id': storeId,
          if (itemIds != null && itemIds.isNotEmpty) 'item_ids': itemIds,
          'replace_cart': replaceCart,
        },
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return BulkAddToCartResult.fromJson(data);
      }
      return const BulkAddToCartResult();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ---- Recently Viewed ----
  Future<List<RecentlyViewedItemModel>> listRecentlyViewed() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.recentlyViewed,
      );
      return _extractList(res.data?['data'])
          .map(RecentlyViewedItemModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> clearRecentlyViewed() async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.recentlyViewed);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ---- Stock Alerts ----
  Future<List<StockAlertModel>> listStockAlerts() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.stockAlerts,
      );
      return _extractList(res.data?['data'])
          .map(StockAlertModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<StockAlertModel> createStockAlert({
    required int storeId,
    required int productId,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.stockAlerts,
        data: {'store_id': storeId, 'product_id': productId},
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return StockAlertModel.fromJson(data);
      }
      return StockAlertModel(
        id: 0,
        productId: productId,
        storeId: storeId,
        productName: 'Product',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteStockAlert(int alertId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.stockAlertDetail(alertId),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ---- Shopping Lists ----
  Future<List<ShoppingListModel>> listShoppingLists() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiEndpoints.lists);
      return _extractList(res.data?['data'])
          .map(ShoppingListModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ShoppingListModel> createShoppingList(String name) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lists,
        data: {'name': name.trim()},
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return ShoppingListModel.fromJson(data);
      }
      return ShoppingListModel(id: 0, name: name.trim());
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ShoppingListModel> getShoppingList(int listId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.listDetail(listId),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return ShoppingListModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.notFound,
        message: 'Shopping list not found.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ShoppingListModel> updateShoppingList({
    required int listId,
    required String name,
    int? repeatEveryDays,
    bool clearRepeat = false,
  }) async {
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.listDetail(listId),
        data: {
          'name': name.trim(),
          if (clearRepeat)
            'repeat_every_days': null
          else
            'repeat_every_days': ?repeatEveryDays,
        },
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return ShoppingListModel.fromJson(data);
      }
      return ShoppingListModel(id: listId, name: name.trim());
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteShoppingList(int listId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.listDetail(listId));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> addListItem({
    required int listId,
    required int productId,
    double quantity = 1,
    String? note,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.listItems(listId),
        data: {
          'product_id': productId,
          'quantity': quantity,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> updateListItem({
    required int listId,
    required int itemId,
    required double quantity,
    String? note,
  }) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.listItemDetail(listId, itemId),
        data: {
          'quantity': quantity,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteListItem({
    required int listId,
    required int itemId,
  }) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.listItemDetail(listId, itemId),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<BulkAddToCartResult> addListToCart({
    required int listId,
    required int storeId,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.listAddToCart(listId),
        data: {'store_id': storeId},
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return BulkAddToCartResult.fromJson(data);
      }
      return const BulkAddToCartResult();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final phase9RepositoryProvider = Provider<Phase9Repository>((ref) {
  return Phase9Repository(ref.watch(dioProvider));
});
