import 'package:dio/dio.dart';

/// Standard error codes documented in `openapi.yaml` and `/api-docs` (52 codes).
/// Always branch on `error_code`, never on human-readable `message`.
class ApiErrorCodes {
  ApiErrorCodes._();

  // General / HTTP
  static const String validationFailed = 'VALIDATION_FAILED';
  static const String unauthenticated = 'UNAUTHENTICATED';
  static const String forbidden = 'FORBIDDEN';
  static const String notFound = 'NOT_FOUND';
  static const String methodNotAllowed = 'METHOD_NOT_ALLOWED';
  static const String csrfMismatch = 'CSRF_MISMATCH';
  static const String rateLimited = 'RATE_LIMITED';
  static const String serverError = 'SERVER_ERROR';
  static const String serviceUnavailable = 'SERVICE_UNAVAILABLE';
  static const String badRequest = 'BAD_REQUEST';
  static const String payloadTooLarge = 'PAYLOAD_TOO_LARGE';
  static const String appUpdateRequired = 'APP_UPDATE_REQUIRED';

  // Auth / OTP / Account
  static const String invalidCredentials = 'INVALID_CREDENTIALS';
  static const String accountInactive = 'ACCOUNT_INACTIVE';
  static const String ambiguousPhone = 'AMBIGUOUS_PHONE';
  static const String ambiguousEmail = 'AMBIGUOUS_EMAIL';
  static const String otpExpired = 'OTP_EXPIRED';
  static const String otpInvalid = 'OTP_INVALID';
  static const String otpTooManyAttempts = 'OTP_TOO_MANY_ATTEMPTS';
  static const String otpResendTooSoon = 'OTP_RESEND_TOO_SOON';
  static const String otpSendLocked = 'OTP_SEND_LOCKED';
  static const String otpTestModeExistingAccount =
      'OTP_TEST_MODE_EXISTING_ACCOUNT';
  static const String phoneVerificationUnavailable =
      'PHONE_VERIFICATION_UNAVAILABLE';
  static const String emailVerificationUnavailable =
      'EMAIL_VERIFICATION_UNAVAILABLE';
  static const String phoneCountryUnsupported = 'PHONE_COUNTRY_UNSUPPORTED';
  static const String reverifyFailed = 'REVERIFY_FAILED';

  // Addresses / Catalog / Favorites / Coupons
  static const String addressLimit = 'ADDRESS_LIMIT';
  static const String favoritesLimit = 'FAVORITES_LIMIT';
  static const String productNotFound = 'PRODUCT_NOT_FOUND';
  static const String itemUnavailable = 'ITEM_UNAVAILABLE';
  static const String quantityLimit = 'QUANTITY_LIMIT';
  static const String couponNotAvailable = 'COUPON_NOT_AVAILABLE';
  static const String couponNotApplicable = 'COUPON_NOT_APPLICABLE';
  static const String couponMinSpend = 'COUPON_MIN_SPEND';
  static const String couponConflict = 'COUPON_CONFLICT';

  // Cart / Checkout / Orders
  static const String cartStoreMismatch = 'CART_STORE_MISMATCH';
  static const String cartEmpty = 'CART_EMPTY';
  static const String cartPriceChanged = 'CART_PRICE_CHANGED';
  static const String checkoutChanged = 'CHECKOUT_CHANGED';
  static const String idempotencyConflict = 'IDEMPOTENCY_CONFLICT';
  static const String idempotencyInProgress = 'IDEMPOTENCY_IN_PROGRESS';
  static const String orderNotPossible = 'ORDER_NOT_POSSIBLE';
  static const String invalidOrderState = 'INVALID_ORDER_STATE';
  static const String slotFull = 'SLOT_FULL';
  static const String rescheduleLimit = 'RESCHEDULE_LIMIT';
  static const String tooLateToReschedule = 'TOO_LATE_TO_RESCHEDULE';
  static const String orderAlreadyRated = 'ORDER_ALREADY_RATED';
  static const String orderCannotCancel = 'ORDER_CANNOT_CANCEL';
  static const String cancelNeedsSupport = 'CANCEL_NEEDS_SUPPORT';
  static const String cancelWindowClosed = 'CANCEL_WINDOW_CLOSED';
  static const String accountHasActiveOrder = 'ACCOUNT_HAS_ACTIVE_ORDER';
  static const String substitutionExpired = 'SUBSTITUTION_EXPIRED';

  // Client-side synthetic codes
  static const String networkError = 'NETWORK_ERROR';
  static const String timeout = 'TIMEOUT';
}

/// Typed exception thrown by repositories after parsing `ErrorEnvelope`.
class ApiException implements Exception {
  const ApiException({
    required this.errorCode,
    required this.message,
    this.statusCode,
    this.retryAfterSeconds,
    this.fieldErrors = const {},
    this.attemptsLeft,
  });

  final String errorCode;
  final String message;
  final int? statusCode;
  final int? retryAfterSeconds;
  final Map<String, List<String>> fieldErrors;
  final int? attemptsLeft;

  bool get isNetworkIssue =>
      errorCode == ApiErrorCodes.networkError ||
      errorCode == ApiErrorCodes.timeout;

  bool get isRateLimited =>
      statusCode == 429 ||
      errorCode == ApiErrorCodes.rateLimited ||
      errorCode == ApiErrorCodes.otpResendTooSoon ||
      errorCode == ApiErrorCodes.otpSendLocked ||
      errorCode == ApiErrorCodes.otpTooManyAttempts;

  String? firstFieldError(String field) {
    final list = fieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  factory ApiException.fromDioException(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const ApiException(
        errorCode: ApiErrorCodes.timeout,
        message: 'The request timed out. Please check your connection and try again.',
      );
    }

    if (error.type == DioExceptionType.connectionError) {
      return const ApiException(
        errorCode: ApiErrorCodes.networkError,
        message: 'No internet connection. Check your network and try again.',
      );
    }

    final response = error.response;
    final statusCode = response?.statusCode;
    final raw = response?.data;

    final retryHeader = response?.headers.value('retry-after');
    int? retryAfter = retryHeader != null ? int.tryParse(retryHeader) : null;

    if (raw is Map<String, dynamic>) {
      final errorObj = raw['error'];
      String code = (raw['error_code'] as String?)?.trim() ?? '';
      if (code.isEmpty && errorObj is Map<String, dynamic>) {
        code = (errorObj['code'] as String?)?.trim() ?? '';
      }
      if (code.isEmpty) {
        code = _fallbackCodeForStatus(statusCode);
      }

      if (errorObj is Map<String, dynamic> && retryAfter == null) {
        final ra = errorObj['retry_after'];
        if (ra is num) {
          retryAfter = ra.toInt();
        } else if (ra is String) {
          retryAfter = int.tryParse(ra);
        }
      }

      final message = (raw['message'] as String?)?.trim();
      final fieldErrors = <String, List<String>>{};
      int? attemptsLeft;

      final errorsRaw = raw['errors'];
      if (errorsRaw is Map<String, dynamic>) {
        for (final entry in errorsRaw.entries) {
          if (entry.key == 'attempts_left' && entry.value is num) {
            attemptsLeft = (entry.value as num).toInt();
            continue;
          }
          final val = entry.value;
          if (val is List) {
            fieldErrors[entry.key] = val.map((e) => e.toString()).toList();
          } else if (val is String) {
            fieldErrors[entry.key] = [val];
          }
        }
      }

      return ApiException(
        errorCode: code,
        message: (message != null && message.isNotEmpty)
            ? message
            : _fallbackMessageForStatus(statusCode),
        statusCode: statusCode,
        retryAfterSeconds: retryAfter,
        fieldErrors: fieldErrors,
        attemptsLeft: attemptsLeft,
      );
    }

    return ApiException(
      errorCode: _fallbackCodeForStatus(statusCode),
      message: _fallbackMessageForStatus(statusCode),
      statusCode: statusCode,
      retryAfterSeconds: retryAfter,
    );
  }

  static String _fallbackCodeForStatus(int? status) {
    switch (status) {
      case 400:
        return ApiErrorCodes.badRequest;
      case 401:
        return ApiErrorCodes.unauthenticated;
      case 403:
        return ApiErrorCodes.forbidden;
      case 404:
        return ApiErrorCodes.notFound;
      case 413:
        return ApiErrorCodes.payloadTooLarge;
      case 419:
        return ApiErrorCodes.csrfMismatch;
      case 422:
        return ApiErrorCodes.validationFailed;
      case 426:
        return ApiErrorCodes.appUpdateRequired;
      case 429:
        return ApiErrorCodes.rateLimited;
      case 503:
        return ApiErrorCodes.serviceUnavailable;
      default:
        return ApiErrorCodes.serverError;
    }
  }

  static String _fallbackMessageForStatus(int? status) {
    switch (status) {
      case 401:
        return 'Your session expired. Please sign in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested resource was not found.';
      case 426:
        return 'Please update the app to continue.';
      case 429:
        return 'Too many attempts. Please wait and try again.';
      case 503:
        return 'Service is temporarily unavailable. Please try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  @override
  String toString() =>
      'ApiException(errorCode: $errorCode, statusCode: $statusCode, message: $message)';
}
