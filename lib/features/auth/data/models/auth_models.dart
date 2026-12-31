import 'customer_model.dart';

/// Shared payload returned by `/auth/register`, `/auth/login`, and `/auth/otp/verify`.
class AuthResultModel {
  const AuthResultModel({
    required this.token,
    required this.tokenType,
    required this.expiresInDays,
    required this.customer,
  });

  final String token;
  final String tokenType;
  final int expiresInDays;
  final CustomerModel customer;

  factory AuthResultModel.fromJson(Map<String, dynamic> json) {
    final customerJson = json['customer'];
    return AuthResultModel(
      token: (json['token'] as String?) ?? '',
      tokenType: (json['token_type'] as String?) ?? 'Bearer',
      expiresInDays: (json['expires_in_days'] as num?)?.toInt() ?? 30,
      customer: customerJson is Map<String, dynamic>
          ? CustomerModel.fromJson(customerJson)
          : const CustomerModel(id: 0, name: ''),
    );
  }
}

/// Response payload of `POST /auth/check`.
class AuthCheckModel {
  const AuthCheckModel({
    required this.accountExists,
    required this.channel,
  });

  final bool accountExists;
  final String channel; // 'email' | 'phone'

  factory AuthCheckModel.fromJson(Map<String, dynamic> json) {
    return AuthCheckModel(
      accountExists: (json['account_exists'] as bool?) ?? false,
      channel: (json['channel'] as String?) ?? 'email',
    );
  }
}

/// Response payload of `POST /auth/otp/send`.
class OtpSendModel {
  const OtpSendModel({
    required this.channel,
    required this.expiresInSeconds,
    required this.resendAfterSeconds,
    required this.accountExists,
    this.testCode,
  });

  final String channel; // 'email' | 'phone'
  final int expiresInSeconds;
  final int resendAfterSeconds;
  final bool accountExists;
  final String? testCode; // Only present when backend OTP_TEST_MODE is true

  factory OtpSendModel.fromJson(Map<String, dynamic> json) {
    return OtpSendModel(
      channel: (json['channel'] as String?) ?? 'email',
      expiresInSeconds:
          ((json['expires_in_seconds'] ?? json['expires_in']) as num?)
              ?.toInt() ??
          600,
      resendAfterSeconds: (json['resend_after'] as num?)?.toInt() ?? 30,
      accountExists: (json['account_exists'] as bool?) ?? false,
      testCode: json['test_code']?.toString(),
    );
  }
}
