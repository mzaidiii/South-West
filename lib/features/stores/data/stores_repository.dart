import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/store_models.dart';

/// Repository wrapping all 5 Store & Location endpoints in `openapi.yaml`.
class StoresRepository {
  StoresRepository(this._dio);

  final Dio _dio;

  /// `GET /stores` — list active stores with optional search query & coordinates.
  Future<List<StoreModel>> listStores({
    String? query,
    double? lat,
    double? lng,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.stores,
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          'lat': ?lat,
          'lng': ?lng,
          'page': page,
          'per_page': perPage,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(StoreModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /stores/{id}` — store details, hours, fees, holiday note, and ETA.
  Future<StoreModel> getStore(int id, {double? lat, double? lng}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.storeDetail(id),
        queryParameters: {'lat': ?lat, 'lng': ?lng},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return StoreModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.notFound,
        message: 'Store details not found.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `POST /location/resolve` — resolve nearest active store & delivery eligibility.
  Future<LocationResolveModel> resolveLocation({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.locationResolve,
        data: {'latitude': latitude, 'longitude': longitude},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return LocationResolveModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Could not resolve store location.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /stores/{id}/pickup-slots`
  /// Sends `cart_has_kitchen` as `1`/`0` because Laravel's boolean validator
  /// rejects query-string `"true"`/`"false"` with `422`.
  Future<StoreSlotsResponseModel> getPickupSlots({
    required int storeId,
    required String date,
    bool? cartHasKitchen,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.storePickupSlots(storeId),
        queryParameters: {
          'date': date,
          if (cartHasKitchen != null) 'cart_has_kitchen': cartHasKitchen ? 1 : 0,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return StoreSlotsResponseModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Invalid pickup slots response.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /stores/{id}/catering-slots`
  Future<StoreSlotsResponseModel> getCateringSlots({
    required int storeId,
    required String date,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.storeCateringSlots(storeId),
        queryParameters: {'date': date},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return StoreSlotsResponseModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Invalid catering slots response.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final storesRepositoryProvider = Provider<StoresRepository>((ref) {
  return StoresRepository(ref.watch(dioProvider));
});
