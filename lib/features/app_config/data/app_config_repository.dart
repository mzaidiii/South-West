import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'app_config_model.dart';

class AppConfigRepository {
  AppConfigRepository(this._dio);

  final Dio _dio;

  Future<RemoteAppConfig> fetchConfig() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.appConfig,
        options: Options(extra: const {'skipAuth': true}),
      );
      final body = response.data;
      final data = body?['data'];
      if (data is Map<String, dynamic>) {
        return RemoteAppConfig.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Invalid app config response.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final appConfigRepositoryProvider = Provider<AppConfigRepository>((ref) {
  return AppConfigRepository(ref.watch(dioProvider));
});

final remoteAppConfigProvider = FutureProvider<RemoteAppConfig>((ref) {
  return ref.watch(appConfigRepositoryProvider).fetchConfig();
});
