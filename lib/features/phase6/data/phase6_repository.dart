import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/phase6_models.dart';

/// Repository wrapping all 6 Phase 6 endpoints:
/// - `GET /weekly-specials`
/// - `GET /coupons`, `GET /coupons/{id}`, `GET /coupons/clipped`
/// - `POST /coupons/{id}/clip`, `DELETE /coupons/{id}/clip`
class Phase6Repository {
  Phase6Repository(this._dio);

  final Dio _dio;

  Future<List<WeeklySpecialModel>> getWeeklySpecials({int? storeId}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.weeklySpecials,
        queryParameters: {'store_id': ?storeId},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(WeeklySpecialModel.fromJson)
            .toList();
      }
      if (data is Map<String, dynamic> && data['items'] is List) {
        return (data['items'] as List)
            .whereType<Map<String, dynamic>>()
            .map(WeeklySpecialModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<CouponModel>> getCoupons({required int storeId}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.coupons,
        queryParameters: {'store_id': storeId},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic> && data['items'] is List) {
        return (data['items'] as List)
            .whereType<Map<String, dynamic>>()
            .map(CouponModel.fromJson)
            .toList();
      }
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(CouponModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CouponModel> getCouponDetail({
    required int id,
    required int storeId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.couponDetail(id),
        queryParameters: {'store_id': storeId},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return CouponModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.notFound,
        message: 'Coupon not found.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<CouponModel>> getClippedCoupons() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.couponsClipped,
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map((e) => CouponModel.fromJson(e).copyWith(isClipped: true))
            .toList();
      }
      if (data is Map<String, dynamic> && data['items'] is List) {
        return (data['items'] as List)
            .whereType<Map<String, dynamic>>()
            .map((e) => CouponModel.fromJson(e).copyWith(isClipped: true))
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> clipCoupon(int id) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.couponClip(id));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> unclipCoupon(int id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.couponClip(id));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final phase6RepositoryProvider = Provider<Phase6Repository>((ref) {
  return Phase6Repository(ref.watch(dioProvider));
});
