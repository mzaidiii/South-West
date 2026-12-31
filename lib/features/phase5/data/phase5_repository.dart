import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/phase5_models.dart';

/// Repository wrapping Phase 5 endpoints:
/// - `GET /kitchen-menu` & `GET /kitchen-menu/categories`
/// - `GET /catering/products` (unpriced `<= 0` items hidden server-side; max `per_page=50`)
/// - `GET /recipes` & `GET /recipes/{slug}`
class Phase5Repository {
  Phase5Repository(this._dio);

  final Dio _dio;

  Future<KitchenMenuResponseModel> getKitchenMenu({
    required int storeId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.kitchenMenu,
        queryParameters: {'store_id': storeId},
        options: Options(extra: const {'skipAuth': true}),
      );
      return KitchenMenuResponseModel.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<KitchenCategoryModel>> getKitchenCategories({
    required int storeId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.kitchenMenuCategories,
        queryParameters: {'store_id': storeId},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(KitchenCategoryModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Fetches all pages of `GET /catering/products` using the confirmed max
  /// `per_page=50` (unpriced `<= 0` items are hidden server-side as of 2026-12-30).
  Future<List<CateringProductModel>> getCateringProducts({
    required int storeId,
  }) async {
    try {
      final results = <CateringProductModel>[];
      int page = 1;
      int lastPage = 1;
      const int maxPages = 10;

      do {
        final response = await _dio.get<Map<String, dynamic>>(
          ApiEndpoints.cateringProducts,
          queryParameters: {
            'store_id': storeId,
            'page': page,
            'per_page': 50,
          },
          options: Options(extra: const {'skipAuth': true}),
        );
        final data = response.data?['data'];
        if (data is Map<String, dynamic>) {
          final rawItems = data['items'];
          if (rawItems is List) {
            for (final entry in rawItems.whereType<Map<String, dynamic>>()) {
              results.add(CateringProductModel.fromJson(entry));
            }
          }
          final meta = data['meta'];
          if (meta is Map<String, dynamic>) {
            lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
          }
        } else if (data is List) {
          for (final entry in data.whereType<Map<String, dynamic>>()) {
            results.add(CateringProductModel.fromJson(entry));
          }
          break;
        }
        page++;
      } while (page <= lastPage && page <= maxPages);

      return results;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<RecipeModel>> listRecipes({int? storeId}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.recipes,
        queryParameters: {'store_id': ?storeId, 'per_page': 20},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'];
        if (rawItems is List) {
          return rawItems
              .whereType<Map<String, dynamic>>()
              .map(RecipeModel.fromJson)
              .toList();
        }
      } else if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(RecipeModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<RecipeModel> getRecipeDetail(String slug) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.recipeDetail(slug),
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return RecipeModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.notFound,
        message: 'Recipe not found.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final phase5RepositoryProvider = Provider<Phase5Repository>((ref) {
  return Phase5Repository(ref.watch(dioProvider));
});
