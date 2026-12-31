import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../storage/secure_token_store.dart';
import 'api_error.dart';

const _uuid = Uuid();

/// Signals listeners (e.g. AuthController) when the server returns 401
/// or 426 APP_UPDATE_REQUIRED so the app can respond globally.
class ApiEventBus {
  final _unauthorizedController = StreamController<void>.broadcast();
  final _forceUpdateController = StreamController<ApiException>.broadcast();

  Stream<void> get onUnauthorized => _unauthorizedController.stream;
  Stream<ApiException> get onForceUpdate => _forceUpdateController.stream;

  void emitUnauthorized() {
    if (!_unauthorizedController.isClosed) {
      _unauthorizedController.add(null);
    }
  }

  void emitForceUpdate(ApiException error) {
    if (!_forceUpdateController.isClosed) {
      _forceUpdateController.add(error);
    }
  }

  void dispose() {
    _unauthorizedController.close();
    _forceUpdateController.close();
  }
}

final apiEventBusProvider = Provider<ApiEventBus>((ref) {
  final bus = ApiEventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

final dioProvider = Provider<Dio>((ref) {
  final tokenStore = ref.watch(secureTokenStoreProvider);
  final eventBus = ref.watch(apiEventBusProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'X-App-Version': AppConfig.appVersion,
        'X-App-Platform': AppConfig.appPlatform,
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Attach a unique request ID for backend log correlation (max 64 chars).
        options.headers['X-Request-Id'] ??= _uuid.v4();

        // Attach Bearer token if present and caller hasn't opted out.
        final skipAuth = options.extra['skipAuth'] == true;
        if (!skipAuth) {
          final token = await tokenStore.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }
        handler.next(options);
      },
      onError: (error, handler) {
        final apiException = ApiException.fromDioException(error);
        final skipUnauthorizedEvent =
            error.requestOptions.extra['skipAuth'] == true ||
            error.requestOptions.extra['ignoreUnauthorized'] == true;

        if (apiException.statusCode == 426 ||
            apiException.errorCode == ApiErrorCodes.appUpdateRequired) {
          eventBus.emitForceUpdate(apiException);
        } else if (!skipUnauthorizedEvent &&
            (apiException.statusCode == 401 ||
                apiException.errorCode == ApiErrorCodes.unauthenticated)) {
          eventBus.emitUnauthorized();
        }

        handler.next(error);
      },
    ),
  );

  return dio;
});

/// Helper to generate UUID v4 values for `Idempotency-Key` headers on POST /orders.
String generateIdempotencyKey() => _uuid.v4();
