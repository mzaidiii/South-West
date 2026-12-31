/// Phase 7 Cart & Checkout models matching `openapi.yaml` (`CartData`,
/// `CartItem`, `CartLineFlags`, `SelectedOption`, `CheckoutQuote`).
library;

class SelectedOptionModel {
  const SelectedOptionModel({
    required this.id,
    required this.name,
    this.priceDelta = 0,
  });

  final int id;
  final String name;
  final double priceDelta;

  factory SelectedOptionModel.fromJson(Map<String, dynamic> json) {
    return SelectedOptionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      priceDelta: (json['price_delta'] as num?)?.toDouble() ?? 0,
    );
  }
}

class CartItemModel {
  const CartItemModel({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.productId,
    this.menuItemId,
    this.image,
    this.selectedOptions = const [],
    this.priceChanged = false,
    this.stockReduced = false,
    this.previousPrice,
    this.unavailable = false,
    this.limitReached = false,
  });

  final int id;
  final int? productId;
  final int? menuItemId;
  final String name;
  final double quantity;
  final double unitPrice;
  final double lineTotal;
  final String? image;
  final List<SelectedOptionModel> selectedOptions;
  final bool priceChanged;
  final bool stockReduced;
  final double? previousPrice;
  final bool unavailable;
  final bool limitReached;

  bool get isMenuItem => menuItemId != null;

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    final rawOpts = json['selected_options'];
    return CartItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt(),
      menuItemId: (json['menu_item_id'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1,
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      lineTotal: (json['line_total'] as num?)?.toDouble() ?? 0,
      image: json['image'] as String?,
      selectedOptions: rawOpts is List
          ? rawOpts
                .whereType<Map<String, dynamic>>()
                .map(SelectedOptionModel.fromJson)
                .toList()
          : const [],
      priceChanged: (json['price_changed'] as bool?) ?? false,
      stockReduced: (json['stock_reduced'] as bool?) ?? false,
      previousPrice: (json['previous_price'] as num?)?.toDouble(),
      unavailable: (json['unavailable'] as bool?) ?? false,
      limitReached: (json['limit_reached'] as bool?) ?? false,
    );
  }
}

class CartTotalsModel {
  const CartTotalsModel({
    this.subtotal = 0,
    this.tax = 0,
    this.deliveryFee = 0,
    this.serviceFee = 0,
    this.smallOrderFee = 0,
    this.discount = 0,
    this.total = 0,
    this.autoCoupon,
  });

  final double subtotal;
  final double tax;
  final double deliveryFee;
  final double serviceFee;
  final double smallOrderFee;
  final double discount;
  final double total;
  final String? autoCoupon;

  factory CartTotalsModel.fromJson(Map<String, dynamic> json) {
    final rawAuto = json['auto_coupon'];
    final autoCode = rawAuto is Map<String, dynamic>
        ? (rawAuto['code'] ?? rawAuto['title'])?.toString()
        : rawAuto?.toString();
    return CartTotalsModel(
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      tax: ((json['tax'] ?? json['estimated_tax']) as num?)?.toDouble() ?? 0,
      deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ?? 0,
      serviceFee: (json['service_fee'] as num?)?.toDouble() ?? 0,
      smallOrderFee: (json['small_order_fee'] as num?)?.toDouble() ?? 0,
      discount:
          ((json['discount'] ?? json['coupon_discount']) as num?)?.toDouble() ??
          0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
      autoCoupon: autoCode,
    );
  }
}

class CartModel {
  const CartModel({
    this.storeId,
    this.items = const [],
    this.totals = const CartTotalsModel(),
    this.couponCode,
    this.couponHint,
    this.substitutionPreference = 'allow_all',
    this.hasSubstitutionPreference = false,
  });

  final int? storeId;
  final List<CartItemModel> items;
  final CartTotalsModel totals;
  final String? couponCode;
  final String? couponHint;
  final String substitutionPreference; // allow_all | ask_me | no_substitutions
  final bool hasSubstitutionPreference;

  CartModel copyWith({
    int? storeId,
    List<CartItemModel>? items,
    CartTotalsModel? totals,
    String? couponCode,
    String? couponHint,
    String? substitutionPreference,
    bool? hasSubstitutionPreference,
  }) {
    return CartModel(
      storeId: storeId ?? this.storeId,
      items: items ?? this.items,
      totals: totals ?? this.totals,
      couponCode: couponCode ?? this.couponCode,
      couponHint: couponHint ?? this.couponHint,
      substitutionPreference:
          substitutionPreference ?? this.substitutionPreference,
      hasSubstitutionPreference:
          hasSubstitutionPreference ?? this.hasSubstitutionPreference,
    );
  }

  bool get isEmpty => items.isEmpty;
  bool get hasKitchenItems => items.any((i) => i.isMenuItem);
  int get itemCount =>
      items.fold<int>(0, (sum, i) => sum + i.quantity.round());

  factory CartModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawTotals = json['totals'];
    final rawCoupon = json['coupon'];
    final couponCode = rawCoupon is Map<String, dynamic>
        ? rawCoupon['code'] as String?
        : rawCoupon as String?;
    final rawPref = json['substitution_preference'];
    final pref = rawPref is String && rawPref.isNotEmpty ? rawPref : null;
    return CartModel(
      storeId: (json['store_id'] as num?)?.toInt(),
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(CartItemModel.fromJson)
                .toList()
          : const [],
      totals: rawTotals is Map<String, dynamic>
          ? CartTotalsModel.fromJson(rawTotals)
          : const CartTotalsModel(),
      couponCode: couponCode,
      couponHint: json['coupon_hint'] as String?,
      substitutionPreference: pref ?? 'allow_all',
      hasSubstitutionPreference: pref != null,
    );
  }
}

class CheckoutQuoteModel {
  const CheckoutQuoteModel({
    required this.totals,
    this.items = const [],
    this.fulfillment,
    this.deliveryAvailable = true,
    this.etaMinutesMin,
    this.etaMinutesMax,
    this.etaWindow,
    this.paymentMethods = const [],
    this.warnings = const [],
    this.canPlaceOrder = true,
    this.couponCode,
    this.couponHint,
  });

  final CartTotalsModel totals;
  final List<CartItemModel> items;
  final String? fulfillment;
  final bool deliveryAvailable;
  final int? etaMinutesMin;
  final int? etaMinutesMax;
  final String? etaWindow;
  final List<String> paymentMethods;
  final List<String> warnings;
  final bool canPlaceOrder;
  final String? couponCode;
  final String? couponHint;

  factory CheckoutQuoteModel.fromJson(Map<String, dynamic> json) {
    final rawTotals = json['totals'];
    final rawItems = json['items'];
    final rawWarnings = json['warnings'];
    final rawCoupon = json['coupon'];
    final rawPaymentMethods = json['payment_methods'];
    final couponCode = rawCoupon is Map<String, dynamic>
        ? rawCoupon['code'] as String?
        : rawCoupon as String?;

    final warningsList = <String>[];
    if (rawWarnings is List) {
      for (final w in rawWarnings) {
        if (w is String && w.trim().isNotEmpty) {
          warningsList.add(w.trim());
        } else if (w is Map<String, dynamic> && w['message'] is String) {
          warningsList.add((w['message'] as String).trim());
        }
      }
    }

    final etaMin = (json['eta_minutes_min'] as num?)?.toInt();
    final etaMax = (json['eta_minutes_max'] as num?)?.toInt();
    String? etaText = (json['eta_window'] ?? json['eta'])?.toString();
    if (etaText == null && (etaMin != null || etaMax != null)) {
      if (etaMin != null && etaMax != null) {
        etaText = '$etaMin\u2013$etaMax min';
      } else {
        etaText = '${etaMin ?? etaMax} min';
      }
    }

    final methods = <String>[];
    if (rawPaymentMethods is List) {
      for (final m in rawPaymentMethods) {
        if (m is String) {
          methods.add(m);
        } else if (m is Map<String, dynamic>) {
          final label = m['label'] ?? m['code'] ?? m['name'];
          if (label != null) methods.add(label.toString());
        }
      }
    }

    return CheckoutQuoteModel(
      totals: rawTotals is Map<String, dynamic>
          ? CartTotalsModel.fromJson(rawTotals)
          : const CartTotalsModel(),
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(CartItemModel.fromJson)
                .toList()
          : const [],
      fulfillment: json['fulfillment'] as String?,
      deliveryAvailable: (json['delivery_available'] as bool?) ?? true,
      etaMinutesMin: etaMin,
      etaMinutesMax: etaMax,
      etaWindow: etaText,
      paymentMethods: methods,
      warnings: warningsList,
      canPlaceOrder: (json['can_place_order'] as bool?) ?? true,
      couponCode: couponCode,
      couponHint: json['coupon_hint'] as String?,
    );
  }
}

/// Line entry returned inside `POST /cart/switch-store/preview` `lines[]`.
class StoreSwitchLineModel {
  const StoreSwitchLineModel({
    required this.name,
    this.cartItemId,
    this.productId,
    this.menuItemId,
    this.available = true,
    this.oldPrice,
    this.newPrice,
    this.stock,
    this.quantityRequested,
    this.quantityPossible,
    this.reason,
  });

  final int? cartItemId;
  final int? productId;
  final int? menuItemId;
  final String name;
  final bool available;
  final double? oldPrice;
  final double? newPrice;
  final num? stock;
  final num? quantityRequested;
  final num? quantityPossible;
  final String? reason; // stock_short | inactive

  bool get hasPriceChange =>
      oldPrice != null && newPrice != null && oldPrice != newPrice;

  factory StoreSwitchLineModel.fromJson(Map<String, dynamic> json) {
    return StoreSwitchLineModel(
      cartItemId: (json['cart_item_id'] as num?)?.toInt(),
      productId: (json['product_id'] as num?)?.toInt(),
      menuItemId: (json['menu_item_id'] as num?)?.toInt(),
      name: (json['name'] ?? json['title'] ?? 'Item').toString(),
      available: (json['available'] as bool?) ?? true,
      oldPrice: (json['old_price'] as num?)?.toDouble(),
      newPrice: (json['new_price'] as num?)?.toDouble(),
      stock: json['stock'] as num?,
      quantityRequested: json['quantity_requested'] as num?,
      quantityPossible: json['quantity_possible'] as num?,
      reason: json['reason'] as String?,
    );
  }
}

/// Matches confirmed `POST /cart/switch-store/preview` response shape
/// (2026-12-30): `from_store_id`, `to_store_id`, `lines[]`, `totals`,
/// `delivery_available`, `eta_minutes_min`, `eta_minutes_max`, `is_open_now`,
/// `next_open_at`.
class StoreSwitchPreviewModel {
  const StoreSwitchPreviewModel({
    this.fromStoreId,
    this.toStoreId,
    this.lines = const [],
    this.totals,
    this.deliveryAvailable = true,
    this.etaMinutesMin,
    this.etaMinutesMax,
    this.isOpenNow = true,
    this.nextOpenAt,
    this.message,
  });

  final int? fromStoreId;
  final int? toStoreId;
  final List<StoreSwitchLineModel> lines;
  final CartTotalsModel? totals;
  final bool deliveryAvailable;
  final int? etaMinutesMin;
  final int? etaMinutesMax;
  final bool isOpenNow;
  final String? nextOpenAt;
  final String? message;

  List<String> get unavailableItems {
    final items = <String>[];
    for (final line in lines) {
      if (!line.available) {
        final suffix = line.reason == 'stock_short'
            ? ' (only ${line.quantityPossible ?? line.stock ?? 0} in stock)'
            : (line.reason == 'inactive' ? ' (not sold here)' : '');
        items.add('${line.name}$suffix');
      }
    }
    return items;
  }

  List<String> get priceChanges {
    final items = <String>[];
    for (final line in lines) {
      if (line.hasPriceChange) {
        items.add(
          '${line.name}: \$${line.oldPrice!.toStringAsFixed(2)} \u2192 \$${line.newPrice!.toStringAsFixed(2)}',
        );
      }
    }
    return items;
  }

  factory StoreSwitchPreviewModel.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'];
    final rawTotals = json['totals'];
    return StoreSwitchPreviewModel(
      fromStoreId: (json['from_store_id'] as num?)?.toInt(),
      toStoreId: (json['to_store_id'] as num?)?.toInt(),
      lines: rawLines is List
          ? rawLines
                .whereType<Map<String, dynamic>>()
                .map(StoreSwitchLineModel.fromJson)
                .toList()
          : const [],
      totals: rawTotals is Map<String, dynamic>
          ? CartTotalsModel.fromJson(rawTotals)
          : null,
      deliveryAvailable: (json['delivery_available'] as bool?) ?? true,
      etaMinutesMin: (json['eta_minutes_min'] as num?)?.toInt(),
      etaMinutesMax: (json['eta_minutes_max'] as num?)?.toInt(),
      isOpenNow: (json['is_open_now'] as bool?) ?? true,
      nextOpenAt: json['next_open_at'] as String?,
      message: json['message'] as String?,
    );
  }
}
