import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/phase7_models.dart';

/// Repository wrapping all 12 Phase 7 Cart, Checkout Quote, Store-Switch,
/// and Recipe Add-to-Cart endpoints (all require `BearerAuth`).
class Phase7Repository {
  Phase7Repository(this._dio);

  final Dio _dio;

  CartModel _parseCart(Response<Map<String, dynamic>> response) {
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return CartModel.fromJson(data);
    }
    return const CartModel();
  }

  Future<CartModel> getCart() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiEndpoints.cart);
      return _parseCart(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CartModel> clearCart() async {
    try {
      final res = await _dio.delete<Map<String, dynamic>>(ApiEndpoints.cart);
      return _parseCart(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CartModel> addCartItem({
    required int storeId,
    int? productId,
    int? menuItemId,
    required double quantity,
    List<int>? proteinIds,
    List<int>? selectedOptionIds,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.cartItems,
        data: {
          'store_id': storeId,
          'product_id': ?productId,
          'menu_item_id': ?menuItemId,
          'quantity': quantity,
          if (proteinIds != null && proteinIds.isNotEmpty)
            'protein_ids': proteinIds,
          if (selectedOptionIds != null && selectedOptionIds.isNotEmpty)
            'selected_option_ids': selectedOptionIds,
        },
      );
      return _parseCart(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CartModel> updateCartItem({
    required int cartItemId,
    required double quantity,
  }) async {
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.cartItemDetail(cartItemId),
        data: {'quantity': quantity},
      );
      return _parseCart(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CartModel> removeCartItem(int cartItemId) async {
    try {
      final res = await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.cartItemDetail(cartItemId),
      );
      return _parseCart(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CartModel> applyCoupon(String code) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.cartCoupon,
        data: {'code': code.trim()},
      );
      return _parseCart(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CartModel> removeCoupon() async {
    try {
      final res = await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.cartCoupon,
      );
      return _parseCart(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> setSubstitutionPreference({
    required String preference,
    int? storeId,
  }) async {
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.cartSubstitutionPreference,
        data: {
          'substitution_preference': preference,
          'store_id': ?storeId,
        },
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        final saved = data['substitution_preference'];
        if (saved is String && saved.isNotEmpty) return saved;
      }
      return preference;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<StoreSwitchPreviewModel> previewSwitchStore(
    int toStoreId, {
    int? addressId,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.cartSwitchStorePreview,
        data: {
          'to_store_id': toStoreId,
          'address_id': ?addressId,
        },
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return StoreSwitchPreviewModel.fromJson(data);
      }
      return const StoreSwitchPreviewModel();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CartModel> switchStore(
    int toStoreId, {
    bool confirm = true,
    bool? makeHomeStore,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.cartSwitchStore,
        data: {
          'to_store_id': toStoreId,
          'confirm': confirm,
          'make_home_store': ?makeHomeStore,
        },
      );
      return _parseCart(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CheckoutQuoteModel> quoteCheckout({
    required int storeId,
    required String fulfillment,
    int? addressId,
    String deliverySpeed = 'standard',
    String? scheduledFor,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.checkoutQuote,
        data: {
          'store_id': storeId,
          'fulfillment': fulfillment,
          'address_id': ?addressId,
          if (fulfillment == 'delivery') 'delivery_speed': deliverySpeed,
          'scheduled_for': ?scheduledFor,
        },
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return CheckoutQuoteModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Invalid checkout quote response.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> addRecipeToCart({
    required int recipeId,
    int? storeId,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.recipeAddToCart(recipeId),
        data: {'store_id': ?storeId},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final phase7RepositoryProvider = Provider<Phase7Repository>((ref) {
  return Phase7Repository(ref.watch(dioProvider));
});
