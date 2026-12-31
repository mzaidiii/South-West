import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/address_model.dart';

/// Repository wrapping all 5 Address endpoints (`BearerAuth` required).
/// Request bodies match API v1.14.0 (`instructions`, text max 500).
class AddressesRepository {
  AddressesRepository(this._dio);

  final Dio _dio;

  Future<List<AddressModel>> listAddresses() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.addresses,
      );
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(AddressModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AddressModel> createAddress(Map<String, dynamic> payload) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.addresses,
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return AddressModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Invalid create address response.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AddressModel> updateAddress(
    int id,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.addressDetail(id),
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return AddressModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Invalid update address response.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteAddress(int id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.addressDetail(id));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AddressModel> setDefaultAddress(int id) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.addressSetDefault(id),
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return AddressModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Invalid set default address response.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final addressesRepositoryProvider = Provider<AddressesRepository>((ref) {
  return AddressesRepository(ref.watch(dioProvider));
});
