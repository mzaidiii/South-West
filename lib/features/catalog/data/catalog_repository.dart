import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/catalog_models.dart';

/// Repository wrapping Home, Catalog, Kitchen Menu, and Search endpoints.
class CatalogRepository {
  CatalogRepository(this._dio);

  final Dio _dio;

  /// `GET /home?store_id=<id>&mode=<delivery|pickup>` (supports guest + auth).
  Future<HomePayloadModel> getHome({
    required int storeId,
    String mode = 'delivery',
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.home,
        queryParameters: {'store_id': storeId, 'mode': mode},
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return HomePayloadModel.fromJson(data);
      }
      return const HomePayloadModel();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /categories?store_id=<id>`
  Future<List<CategoryModel>> getCategories({
    required int storeId,
    int page = 1,
    int perPage = 50,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.categories,
        queryParameters: {
          'store_id': storeId,
          'page': page,
          'per_page': perPage,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(CategoryModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /categories/{id}/products?store_id=<id>`
  Future<List<ProductItemModel>> getCategoryProducts({
    required int categoryId,
    required int storeId,
    CatalogFilters filters = const CatalogFilters(),
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.categoryProducts(categoryId),
        queryParameters: {
          'store_id': storeId,
          'sort': filters.sort == 'relevance' ? 'name' : filters.sort,
          if (filters.inStock) 'in_stock': true,
          if (filters.onSale) 'on_sale': true,
          'min_price': ?filters.minPrice,
          'max_price': ?filters.maxPrice,
          'page': page,
          'per_page': perPage,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(ProductItemModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /products/{id}?store_id=<id>`
  Future<ProductItemModel> getProduct({
    required int productId,
    required int storeId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.productDetail(productId),
        queryParameters: {'store_id': storeId},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return ProductItemModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.productNotFound,
        message: 'Product not found.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /products/barcode/{code}` — supports single product or multiple match payloads.
  /// Returns an empty list on `404` (barcode not linked to any product yet).
  Future<List<ProductItemModel>> lookupByBarcode({
    required String code,
    int? storeId,
  }) async {
    final cleaned = code.trim();
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.productBarcode(Uri.encodeComponent(cleaned)),
        queryParameters: {'store_id': ?storeId},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(ProductItemModel.fromJson)
            .toList();
      }
      if (data is Map<String, dynamic>) {
        final nestedList = data['products'] ?? data['matches'] ?? data['items'];
        if (nestedList is List) {
          return nestedList
              .whereType<Map<String, dynamic>>()
              .map(ProductItemModel.fromJson)
              .toList();
        }
        return [ProductItemModel.fromJson(data)];
      }
      return const [];
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final apiErr = ApiException.fromDioException(e);
      if (status == 404 ||
          apiErr.errorCode == ApiErrorCodes.productNotFound ||
          apiErr.errorCode == ApiErrorCodes.notFound) {
        return const [];
      }
      throw apiErr;
    }
  }

  /// `GET /search?store_id=<id>&q=<query>`
  Future<({List<ProductItemModel> items, String? correctedQuery})> search({
    required int storeId,
    required String query,
    CatalogFilters filters = const CatalogFilters(),
    String type = 'all',
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.search,
        queryParameters: {
          'store_id': storeId,
          'q': query.trim(),
          'type': type,
          'category_id': ?filters.categoryId,
          'sort': filters.sort,
          if (filters.inStock) 'in_stock': true,
          if (filters.onSale) 'on_sale': true,
          'min_price': ?filters.minPrice,
          'max_price': ?filters.maxPrice,
          'page': page,
          'per_page': perPage,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      final meta = response.data?['meta'];
      final items = data is List
          ? data
                .whereType<Map<String, dynamic>>()
                .map(ProductItemModel.fromJson)
                .toList()
          : const <ProductItemModel>[];
      final corrected = meta is Map<String, dynamic>
          ? meta['corrected_query'] as String?
          : null;
      return (items: items, correctedQuery: corrected);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /search/suggest?store_id=<id>&q=<query>`
  Future<List<SearchSuggestionModel>> suggest({
    required int storeId,
    required String query,
  }) async {
    if (query.trim().length < 2) return const [];
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.searchSuggest,
        queryParameters: {'store_id': storeId, 'q': query.trim()},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(SearchSuggestionModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /search/popular?store_id=<id>`
  Future<List<String>> getPopularSearches({int? storeId}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.searchPopular,
        queryParameters: {'store_id': ?storeId},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .map((e) => e is Map ? (e['query'] ?? e['term'] ?? '').toString() : e.toString())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return const [];
    } on DioException {
      return const [];
    }
  }

  /// `GET /search/history` (BearerAuth)
  Future<List<String>> getSearchHistory() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.searchHistory,
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .map((e) => e is Map ? (e['query'] ?? e['term'] ?? '').toString() : e.toString())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return const [];
    } on DioException {
      return const [];
    }
  }

  /// `DELETE /search/history` (BearerAuth)
  Future<void> clearSearchHistory() async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.searchHistory);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(ref.watch(dioProvider));
});
