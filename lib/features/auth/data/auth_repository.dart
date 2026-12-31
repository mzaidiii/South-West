import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/auth_models.dart';
import 'models/customer_model.dart';

enum AuthChannel { email, phone }

/// Repository wrapping all 6 Authentication endpoints + `GET /me`.
class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _extractData(Response<Map<String, dynamic>> response) {
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) return data;
    throw const ApiException(
      errorCode: ApiErrorCodes.serverError,
      message: 'Unexpected response format from server.',
    );
  }

  /// `POST /auth/check` — checks whether an account exists for email or US phone.
  Future<AuthCheckModel> checkAccount({
    required AuthChannel channel,
    required String value,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authCheck,
        data: channel == AuthChannel.email
            ? {'email': value.trim()}
            : {'phone': value.trim()},
        options: Options(extra: const {'skipAuth': true}),
      );
      return AuthCheckModel.fromJson(_extractData(response));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `POST /auth/otp/send` — sends 4-digit OTP to US phone or email.
  Future<OtpSendModel> sendOtp({
    required AuthChannel channel,
    required String value,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authOtpSend,
        data: channel == AuthChannel.email
            ? {'email': value.trim()}
            : {'phone': value.trim()},
        options: Options(extra: const {'skipAuth': true}),
      );
      return OtpSendModel.fromJson(_extractData(response));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `POST /auth/otp/verify` — verifies 4-digit OTP and returns Bearer token + customer.
  Future<AuthResultModel> verifyOtp({
    required AuthChannel channel,
    required String value,
    required String code,
    String? name,
    int? storeId,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (channel == AuthChannel.email)
          'email': value.trim()
        else
          'phone': value.trim(),
        'code': code.trim(),
        'device_name': AppConfig.deviceName,
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        'store_id': ?storeId,
      };
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authOtpVerify,
        data: payload,
        options: Options(extra: const {'skipAuth': true}),
      );
      return AuthResultModel.fromJson(_extractData(response));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `POST /auth/login` — signs in with email or phone + password.
  Future<AuthResultModel> loginWithPassword({
    required AuthChannel channel,
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authLogin,
        data: {
          if (channel == AuthChannel.email)
            'email': identifier.trim()
          else
            'phone': identifier.trim(),
          'password': password,
          'device_name': AppConfig.deviceName,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      return AuthResultModel.fromJson(_extractData(response));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `POST /auth/register` — registers a new customer account with password.
  Future<AuthResultModel> registerWithPassword({
    required String name,
    required String email,
    required String phone,
    required String password,
    int? storeId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authRegister,
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'password': password,
          'device_name': AppConfig.deviceName,
          'store_id': ?storeId,
        },
        options: Options(extra: const {'skipAuth': true}),
      );
      return AuthResultModel.fromJson(_extractData(response));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /me` — verifies persisted Bearer token and loads customer profile.
  Future<CustomerModel> fetchMe() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.me);
      return CustomerModel.fromJson(_extractData(response));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `POST /auth/logout` — revokes current Sanctum Bearer token on server.
  Future<void> logout() async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authLogout,
        options: Options(extra: const {'ignoreUnauthorized': true}),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider));
});
