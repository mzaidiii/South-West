/// Address entity matching `components/schemas/Address` in `openapi.yaml`.
class AddressModel {
  const AddressModel({
    required this.id,
    required this.line1,
    required this.city,
    required this.state,
    required this.zip,
    this.label,
    this.name,
    this.phone,
    this.line2,
    this.gateCode,
    this.instructions,
    this.isDefault = false,
  });

  final int id;
  final String? label;
  final String? name;
  final String? phone;
  final String line1;
  final String? line2;
  final String city;
  final String state;
  final String zip;
  final String? gateCode;
  final String? instructions;
  final bool isDefault;

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    return AddressModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      label: json['label'] as String?,
      name: json['name'] as String?,
      phone: json['phone'] as String?,
      line1: (json['line1'] as String?) ?? '',
      line2: json['line2'] as String?,
      city: (json['city'] as String?) ?? '',
      state: (json['state'] as String?) ?? '',
      zip: (json['zip']?.toString()) ?? '',
      gateCode: json['gate_code'] as String?,
      instructions: json['instructions'] as String?,
      isDefault: (json['is_default'] as bool?) ?? false,
    );
  }

  /// Request body matching API v1.14.0 `Address` schema.
  /// `instructions` is optional text (max 500 chars).
  Map<String, dynamic> toPayload() {
    return {
      'label': ?label,
      'name': ?name,
      'phone': ?phone,
      'line1': line1,
      'line2': ?line2,
      'city': city,
      'state': state,
      'zip': zip,
      'gate_code': ?gateCode,
      'instructions': ?instructions,
      'is_default': isDefault,
    };
  }
}
