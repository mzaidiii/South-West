/// Response payload of `GET /app/config`.
class RemoteAppConfig {
  const RemoteAppConfig({
    required this.minVersion,
    required this.apiVersion,
    required this.otpTestMode,
    required this.otpLength,
    required this.supportPhone,
    required this.supportEmail,
    this.serverTime,
  });

  final String minVersion;
  final String apiVersion;
  final bool otpTestMode;
  final int otpLength;
  final String supportPhone;
  final String supportEmail;
  final String? serverTime;

  factory RemoteAppConfig.fromJson(Map<String, dynamic> json) {
    return RemoteAppConfig(
      minVersion: (json['min_version'] as String?) ?? '1.0.0',
      apiVersion: (json['api_version'] as String?) ?? '1.0.0',
      otpTestMode: (json['otp_test_mode'] as bool?) ?? false,
      otpLength: (json['otp_length'] as num?)?.toInt() ?? 4,
      supportPhone: (json['support_phone'] as String?) ?? '',
      supportEmail: (json['support_email'] as String?) ?? '',
      serverTime: json['server_time'] as String?,
    );
  }
}
