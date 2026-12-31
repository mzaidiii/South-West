/// Phase 6 models matching backend v1.14.0 response shapes (confirmed 2026-12-30):
/// - `GET /coupons`, `/{id}`, `/clipped`:
///   `{ id, store_id, name, code, type ("percentage"|"fixed"), value, start_date, end_date, clipped }`
/// - `GET /weekly-specials`: plain array of normal Product objects plus
///   `compare_at_price`, `sale_price`, `ends_at` (ended specials are omitted).
///   Fields `regular_price`, `category`, `sold_out`, `is_expired`, `terms` do not exist.
library;

class CouponModel {
  const CouponModel({
    required this.id,
    required this.title,
    this.storeId,
    this.code,
    this.description,
    this.discountType,
    this.discountValue,
    this.minSpend,
    this.limitText,
    this.startsAt,
    this.expiresAt,
    this.eligibleSummary,
    this.isClipped = false,
    this.isApplied = false,
    this.isExpired = false,
    this.estimatedSavings,
    this.hint,
  });

  final int id;
  final int? storeId;
  final String title;
  final String? code;
  final String? description;
  final String? discountType; // percentage | fixed
  final double? discountValue;
  final double? minSpend;
  final String? limitText;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final String? eligibleSummary;
  final bool isClipped;
  final bool isApplied;
  final bool isExpired;
  final double? estimatedSavings;
  final String? hint;

  bool get isExpiringSoon {
    final exp = expiresAt;
    if (exp == null || isExpired) return false;
    final diff = exp.difference(DateTime.now()).inDays;
    return diff >= 0 && diff <= 3;
  }

  String get formattedExpiry {
    final exp = expiresAt;
    if (exp == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[exp.month - 1]} ${exp.day}, ${exp.year}';
  }

  String get subtitle {
    final parts = <String>[];
    if (minSpend != null && minSpend! > 0) {
      parts.add('Min spend \$${minSpend!.toStringAsFixed(0)}');
    } else if (description != null && description!.trim().isNotEmpty) {
      parts.add(description!.trim());
    }
    if (formattedExpiry.isNotEmpty) {
      parts.add(isExpired ? 'Expired $formattedExpiry' : 'Expires $formattedExpiry');
    }
    return parts.join(' \u00B7 ');
  }

  CouponModel copyWith({bool? isClipped, bool? isApplied}) {
    return CouponModel(
      id: id,
      storeId: storeId,
      title: title,
      code: code,
      description: description,
      discountType: discountType,
      discountValue: discountValue,
      minSpend: minSpend,
      limitText: limitText,
      startsAt: startsAt,
      expiresAt: expiresAt,
      eligibleSummary: eligibleSummary,
      isClipped: isClipped ?? this.isClipped,
      isApplied: isApplied ?? this.isApplied,
      isExpired: isExpired,
      estimatedSavings: estimatedSavings,
      hint: hint,
    );
  }

  factory CouponModel.fromJson(Map<String, dynamic> json) {
    final rawStart = json['start_date'] as String?;
    final rawExpiry =
        (json['end_date'] ??
                json['expires_at'] ??
                json['ends_at'] ??
                json['valid_until'])
            as String?;
    final parsedStart = rawStart != null ? DateTime.tryParse(rawStart) : null;
    final parsedExpiry = rawExpiry != null ? DateTime.tryParse(rawExpiry) : null;
    final rawExpired = json['is_expired'] ?? json['expired'];
    final expired = rawExpired is bool
        ? rawExpired
        : (parsedExpiry != null && parsedExpiry.isBefore(DateTime.now()));
    final rawLimit = json['limit_label'] ?? json['per_order_limit'] ?? json['limit'];

    return CouponModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      storeId: (json['store_id'] as num?)?.toInt(),
      title: (json['name'] ?? json['title'] ?? json['code'] ?? 'Coupon')
          .toString(),
      code: json['code'] as String?,
      description: json['description'] as String?,
      discountType: (json['type'] ?? json['discount_type']) as String?,
      discountValue:
          ((json['value'] ?? json['discount_value']) as num?)?.toDouble(),
      minSpend:
          ((json['min_spend'] ?? json['minimum_spend']) as num?)?.toDouble(),
      limitText: rawLimit?.toString(),
      startsAt: parsedStart,
      expiresAt: parsedExpiry,
      eligibleSummary:
          (json['eligible_summary'] ?? json['applies_to']) as String?,
      isClipped: (json['clipped'] ?? json['is_clipped']) as bool? ?? false,
      isApplied: (json['is_applied'] ?? json['applied']) as bool? ?? false,
      isExpired: expired,
      estimatedSavings:
          ((json['estimated_savings'] ?? json['savings']) as num?)?.toDouble(),
      hint: json['hint'] as String?,
    );
  }
}

class WeeklySpecialModel {
  const WeeklySpecialModel({
    required this.id,
    required this.name,
    required this.specialPrice,
    this.productId,
    this.regularPrice,
    this.sizeLabel,
    this.categoryName,
    this.image,
    this.dateLabel,
    this.startsAt,
    this.endsAt,
    this.available = true,
    this.soldOut = false,
    this.isExpired = false,
    this.terms,
  });

  final int id;
  final int? productId;
  final String name;
  final double specialPrice;
  final double? regularPrice;
  final String? sizeLabel;
  final String? categoryName;
  final String? image;
  final String? dateLabel;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool available;
  final bool soldOut;
  final bool isExpired;
  final String? terms;

  double? get savingsAmount {
    if (regularPrice == null || regularPrice! <= specialPrice) return null;
    return regularPrice! - specialPrice;
  }

  factory WeeklySpecialModel.fromJson(Map<String, dynamic> json) {
    final cat = json['category'];
    final rawEnds = (json['ends_at'] ?? json['valid_until']) as String?;
    final rawStarts = (json['starts_at'] ?? json['valid_from']) as String?;
    final parsedEnds = rawEnds != null ? DateTime.tryParse(rawEnds) : null;
    final parsedStarts = rawStarts != null ? DateTime.tryParse(rawStarts) : null;
    final rawExpired = json['is_expired'] ?? json['expired'];
    final expired = rawExpired is bool
        ? rawExpired
        : (parsedEnds != null && parsedEnds.isBefore(DateTime.now()));

    final id = (json['id'] as num?)?.toInt() ?? 0;
    return WeeklySpecialModel(
      id: id,
      productId: (json['product_id'] as num?)?.toInt() ?? (id > 0 ? id : null),
      name: (json['name'] ?? json['title'] ?? 'Special').toString(),
      specialPrice:
          ((json['sale_price'] ?? json['special_price'] ?? json['price'])
                  as num?)
              ?.toDouble() ??
          0,
      regularPrice:
          ((json['compare_at_price'] ?? json['regular_price'] ?? json['was_price'])
                  as num?)
              ?.toDouble(),
      sizeLabel: (json['size_label'] ?? json['unit']) as String?,
      categoryName: cat is Map<String, dynamic>
          ? cat['name'] as String?
          : cat as String?,
      image: json['image'] as String?,
      dateLabel: json['date_label'] as String?,
      startsAt: parsedStarts,
      endsAt: parsedEnds,
      available: (json['available'] as bool?) ?? true,
      soldOut: (json['sold_out'] as bool?) ?? false,
      isExpired: expired,
      terms: (json['terms'] ?? json['description']) as String?,
    );
  }
}
