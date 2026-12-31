/// Customer entity matching `openapi.yaml` auth responses and `GET /me`.
class CustomerModel {
  const CustomerModel({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.address,
    this.area,
    this.birthday,
    this.smsOptIn = false,
    this.profileComplete,
    this.favoriteStoreId,
    this.favoriteStoreName,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? email;
  final String? phone;
  final String? address;
  final String? area;
  final String? birthday;
  final bool smsOptIn;
  final bool? profileComplete;
  final int? favoriteStoreId;
  final String? favoriteStoreName;
  final String? createdAt;

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    final store = json['favorite_store'];
    return CustomerModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      area: json['area'] as String?,
      birthday: json['birthday'] as String?,
      smsOptIn: (json['sms_opt_in'] as bool?) ?? false,
      profileComplete: json['profile_complete'] as bool?,
      favoriteStoreId: (json['favorite_store_id'] as num?)?.toInt(),
      favoriteStoreName: store is Map<String, dynamic>
          ? store['name'] as String?
          : null,
      createdAt: json['created_at'] as String?,
    );
  }
}
