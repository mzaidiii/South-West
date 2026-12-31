/// Phase 8 models matching `openapi.yaml` (v1.14.0) for Orders, Tracking,
/// Curbside Pickup, Reorder, Substitutions, Payment Status, and Refunds.
library;

import '../../../phase7/data/models/phase7_models.dart';

class OrderItemModel {
  const OrderItemModel({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.productId,
    this.menuItemId,
    this.image,
    this.selectedOptions = const [],
    this.substitutionStatus,
    this.substituteName,
    this.substitutePrice,
    this.substituteImage,
    this.substitutionExpiresAt,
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
  final String? substitutionStatus; // pending | proposed | accepted | rejected | expired
  final String? substituteName;
  final double? substitutePrice;
  final String? substituteImage;
  final String? substitutionExpiresAt;

  bool get needsSubstitutionAction =>
      substitutionStatus == 'pending' ||
      substitutionStatus == 'proposed' ||
      (substituteName != null &&
          substituteName!.isNotEmpty &&
          substitutionStatus != 'accepted' &&
          substitutionStatus != 'rejected' &&
          substitutionStatus != 'expired');

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    final rawOpts = json['selected_options'];
    final rawSub = json['substitution'] ?? json['proposed_substitute'];
    final subMap = rawSub is Map<String, dynamic> ? rawSub : null;
    final qty = (json['quantity'] as num?)?.toDouble() ?? 1;
    final unit =
        ((json['unit_price'] ?? json['price']) as num?)?.toDouble() ?? 0;
    final line =
        ((json['line_total'] ?? json['total']) as num?)?.toDouble() ??
        (unit * qty);

    return OrderItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt(),
      menuItemId: (json['menu_item_id'] as num?)?.toInt(),
      name: (json['name'] ?? json['product_name'] ?? 'Item').toString(),
      quantity: qty,
      unitPrice: unit,
      lineTotal: line,
      image: json['image'] as String?,
      selectedOptions: rawOpts is List
          ? rawOpts
                .whereType<Map<String, dynamic>>()
                .map(SelectedOptionModel.fromJson)
                .toList()
          : const [],
      substitutionStatus:
          (json['substitution_status'] ?? subMap?['status']) as String?,
      substituteName:
          (json['substitute_name'] ?? subMap?['name']) as String?,
      substitutePrice:
          ((json['substitute_price'] ?? subMap?['price']) as num?)?.toDouble(),
      substituteImage:
          (json['substitute_image'] ?? subMap?['image']) as String?,
      substitutionExpiresAt:
          (json['substitution_expires_at'] ?? subMap?['expires_at']) as String?,
    );
  }
}

class OrderTimelineEntryModel {
  const OrderTimelineEntryModel({
    required this.status,
    required this.label,
    this.timestamp,
  });

  final String status;
  final String label;
  final String? timestamp;

  factory OrderTimelineEntryModel.fromJson(Map<String, dynamic> json) {
    return OrderTimelineEntryModel(
      status: (json['status'] ?? '').toString(),
      label: (json['label'] ?? json['status'] ?? '').toString(),
      timestamp: json['timestamp']?.toString(),
    );
  }
}

class CurbsideVehicleModel {
  const CurbsideVehicleModel({
    this.make,
    this.color,
    this.plateLast4,
    this.arrivalSpot,
    this.arrivedAt,
    this.acknowledgedAt,
    this.handedOverAt,
    this.staffName,
  });

  final String? make;
  final String? color;
  final String? plateLast4;
  final String? arrivalSpot;
  final String? arrivedAt;
  final String? acknowledgedAt;
  final String? handedOverAt;
  final String? staffName;

  String get displayLabel {
    final parts = <String>[
      if (color != null && color!.isNotEmpty) color!,
      if (make != null && make!.isNotEmpty) make!,
    ];
    if (parts.isEmpty) return 'Vehicle added';
    final plate = (plateLast4 != null && plateLast4!.isNotEmpty)
        ? ' \u2022 $plateLast4'
        : '';
    return '${parts.join(' ')}$plate';
  }

  factory CurbsideVehicleModel.fromJson(Map<String, dynamic> json) {
    final vehicle = json['vehicle'] is Map<String, dynamic>
        ? json['vehicle'] as Map<String, dynamic>
        : json;
    return CurbsideVehicleModel(
      make: vehicle['make'] as String?,
      color: vehicle['color'] as String?,
      plateLast4: (vehicle['plate_last4'] ?? vehicle['plate'])?.toString(),
      arrivalSpot:
          (json['arrival_spot'] ?? json['spot'] ?? vehicle['arrival_spot'] ?? vehicle['spot'])
              as String?,
      arrivedAt: json['arrived_at'] as String?,
      acknowledgedAt: json['acknowledged_at'] as String?,
      handedOverAt: json['handed_over_at'] as String?,
      staffName: (json['staff_name'] ?? json['team_member']) as String?,
    );
  }
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.status,
    this.orderNumber,
    this.storeId,
    this.storeName,
    this.storePhone,
    this.fulfillment = 'delivery',
    this.orderType,
    this.paymentMethod,
    this.paymentStatus,
    this.paymentUrl,
    this.retryPaymentUrl,
    this.addressSummary,
    this.recipientName,
    this.scheduledFor,
    this.pickupSlot,
    this.createdAt,
    this.deliveredAt,
    this.etaMinutes,
    this.etaLabel,
    this.driverName,
    this.driverVehicle,
    this.stopsAway,
    this.deliveryAttempts,
    this.lastAttemptReason,
    this.returnedToStore = false,
    this.statusMessage,
    this.cancelReason,
    this.canCancel = false,
    this.canReorder = false,
    this.canRetryPayment = false,
    this.canReschedule = false,
    this.canRate = false,
    this.hasRating = false,
    this.itemsCount,
    this.items = const [],
    this.timeline = const [],
    this.totals = const CartTotalsModel(),
    this.curbside,
  });

  final int id;
  final String status;
  final String? orderNumber;
  final int? storeId;
  final String? storeName;
  final String? storePhone;
  final String fulfillment; // delivery | pickup | curbside
  final String? orderType; // grocery | catering | kitchen
  final String? paymentMethod;
  final String? paymentStatus;
  final String? paymentUrl;
  final String? retryPaymentUrl;
  final String? addressSummary;
  final String? recipientName;
  final String? scheduledFor;
  final String? pickupSlot;
  final String? createdAt;
  final String? deliveredAt;
  final int? etaMinutes;
  final String? etaLabel;
  final String? driverName;
  final String? driverVehicle;
  final int? stopsAway;
  final int? deliveryAttempts;
  final String? lastAttemptReason;
  final bool returnedToStore;
  final String? statusMessage;
  final String? cancelReason;
  final bool canCancel;
  final bool canReorder;
  final bool canRetryPayment;
  final bool canReschedule;
  final bool canRate;
  final bool hasRating;
  final int? itemsCount;
  final List<OrderItemModel> items;
  final List<OrderTimelineEntryModel> timeline;
  final CartTotalsModel totals;
  final CurbsideVehicleModel? curbside;

  String get displayNumber =>
      (orderNumber != null && orderNumber!.isNotEmpty) ? orderNumber! : '#$id';

  bool get isCatering =>
      orderType == 'catering' ||
      displayNumber.toUpperCase().contains('CTR');

  bool get isPickup => fulfillment == 'pickup' || fulfillment == 'curbside';

  bool get isTerminal => const {
    'delivered',
    'completed',
    'picked_up',
    'cancelled',
    'canceled',
    'cancelled_by_store',
    'returned',
    'refunded',
  }.contains(status.toLowerCase());

  bool get isActive => !isTerminal;

  bool get isCompleted => const {
    'delivered',
    'completed',
    'picked_up',
  }.contains(status.toLowerCase());

  bool get isCancelled => const {
    'cancelled',
    'canceled',
    'cancelled_by_store',
  }.contains(status.toLowerCase());

  int get totalItemQuantity {
    if (itemsCount != null && itemsCount! > 0) return itemsCount!;
    return items.fold<int>(0, (sum, i) => sum + i.quantity.round());
  }

  /// 0–5 progress step for the green dot progress bar in Figma `5:12580`.
  int get progressStep {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'confirmed':
      case 'placed':
        return 1;
      case 'preparing':
      case 'packing':
      case 'in_progress':
        return 2;
      case 'ready':
      case 'ready_for_pickup':
      case 'ready_for_driver':
      case 'finding_driver':
        return 3;
      case 'driver_assigned':
      case 'picked_up_by_driver':
        return 4;
      case 'out_for_delivery':
      case 'arriving':
        return 5;
      case 'delivered':
      case 'completed':
      case 'picked_up':
        return 6;
      default:
        return 1;
    }
  }

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'placed':
      case 'confirmed':
        return 'Order confirmed';
      case 'preparing':
      case 'packing':
      case 'in_progress':
        return 'Preparing your order';
      case 'ready':
      case 'ready_for_pickup':
        return 'Ready for pickup';
      case 'ready_for_driver':
        return 'Ready for driver';
      case 'finding_driver':
        return 'Finding your delivery partner';
      case 'no_driver':
      case 'driver_not_found':
        return "We couldn't find a driver right now";
      case 'driver_assigned':
        return 'Driver assigned';
      case 'driver_cancelled':
        return 'Driver cancelled';
      case 'out_for_delivery':
        return 'Out for delivery';
      case 'delayed':
      case 'delivery_delayed':
        return 'Delivery delayed';
      case 'delivered':
      case 'completed':
        return 'Order delivered';
      case 'picked_up':
        return 'Order picked up';
      case 'cancelled':
      case 'canceled':
        return 'Order cancelled';
      case 'cancelled_by_store':
        return 'Cancelled by store';
      case 'customer_unreachable':
        return "We couldn't reach you";
      case 'address_issue':
        return 'Delivery address issue';
      case 'delivery_failed':
      case 'delivery_attempt_failed':
        return 'Delivery attempt failed';
      case 'returned':
        return 'Order returned';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['lines'];
    final rawTotals = json['totals'];
    final rawStore = json['store'];
    final rawAddr = json['address'];
    final rawDriver = json['driver'];
    final rawCurbside = json['curbside'];
    final rawStatus = (json['status'] ?? 'pending').toString();

    final totals = rawTotals is Map<String, dynamic>
        ? CartTotalsModel.fromJson(rawTotals)
        : CartTotalsModel(
            subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
            tax: (json['tax'] as num?)?.toDouble() ?? 0,
            deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ?? 0,
            serviceFee: (json['service_fee'] as num?)?.toDouble() ?? 0,
            discount: (json['discount'] as num?)?.toDouble() ?? 0,
            total: (json['total'] as num?)?.toDouble() ?? 0,
          );

    String? addressText;
    String? recipient;
    if (rawAddr is Map<String, dynamic>) {
      final line1 = rawAddr['line1']?.toString() ?? '';
      final city = rawAddr['city']?.toString() ?? '';
      addressText = [line1, city].where((s) => s.isNotEmpty).join(', ');
      recipient = rawAddr['name']?.toString();
    } else if (rawAddr is String && rawAddr.isNotEmpty) {
      addressText = rawAddr;
    } else {
      addressText = json['delivery_address'] as String?;
    }

    final storeMap = rawStore is Map<String, dynamic> ? rawStore : null;
    final driverMap = rawDriver is Map<String, dynamic> ? rawDriver : null;
    final etaMin = (json['eta_minutes'] ?? json['eta_minutes_min']) as num?;
    final lowerStatus = rawStatus.toLowerCase();

    final rawTimeline = json['timeline'];
    final rawRetryFlag = json['can_retry_payment'];
    final lowerPayStatus = (json['payment_status'] as String?)?.toLowerCase();

    return OrderModel(
      id: (json['id'] ?? json['order_id'] as num?) is num
          ? ((json['id'] ?? json['order_id']) as num).toInt()
          : 0,
      status: rawStatus,
      orderNumber: (json['invoice_number'] ??
              json['order_number'] ??
              json['number'] ??
              json['reference'])
          ?.toString(),
      storeId:
          ((json['store_id'] ?? storeMap?['id']) as num?)?.toInt(),
      storeName: (json['store_name'] ?? storeMap?['name']) as String?,
      storePhone: (json['store_phone'] ?? storeMap?['phone']) as String?,
      fulfillment: (json['fulfillment'] ?? 'delivery').toString(),
      orderType: (json['order_type'] ?? json['type']) as String?,
      paymentMethod: json['payment_method'] as String?,
      paymentStatus: json['payment_status'] as String?,
      paymentUrl: (json['payment_url'] ?? json['hpp_url']) as String?,
      retryPaymentUrl: json['retry_payment_url'] as String?,
      addressSummary: addressText,
      recipientName: recipient,
      scheduledFor: json['scheduled_for'] as String?,
      pickupSlot: json['pickup_slot'] as String?,
      createdAt: json['created_at'] as String?,
      deliveredAt: json['delivered_at'] as String?,
      etaMinutes: etaMin?.toInt(),
      etaLabel: (json['eta_label'] ?? json['arriving_at']) as String?,
      driverName: (json['driver_name'] ?? driverMap?['name']) as String?,
      driverVehicle:
          (json['driver_vehicle'] ?? driverMap?['vehicle']) as String?,
      stopsAway: (json['stops_away'] as num?)?.toInt(),
      deliveryAttempts: (json['delivery_attempts'] as num?)?.toInt(),
      lastAttemptReason: json['last_attempt_reason'] as String?,
      returnedToStore: (json['returned_to_store'] as bool?) ?? false,
      statusMessage: (json['status_message'] ?? json['message']) as String?,
      cancelReason: json['cancel_reason'] as String?,
      canCancel:
          (json['can_cancel'] as bool?) ??
          (lowerStatus == 'pending' || lowerStatus == 'confirmed'),
      canReorder: (json['can_reorder'] as bool?) ?? true,
      canRetryPayment: rawRetryFlag is bool
          ? rawRetryFlag
          : (json['payment_method'] == 'card' &&
                (lowerPayStatus == 'failed' || lowerPayStatus == 'unpaid')),
      canReschedule:
          (json['can_reschedule'] as bool?) ??
          (lowerStatus == 'pending' || lowerStatus == 'confirmed'),
      canRate:
          (json['can_rate'] as bool?) ??
          (lowerStatus == 'delivered' ||
              lowerStatus == 'completed' ||
              lowerStatus == 'picked_up'),
      hasRating: (json['has_rating'] as bool?) ?? (json['rating'] != null),
      itemsCount: ((json['item_count'] ?? json['items_count']) as num?)?.toInt(),
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(OrderItemModel.fromJson)
                .toList()
          : const [],
      timeline: rawTimeline is List
          ? rawTimeline
                .whereType<Map<String, dynamic>>()
                .map(OrderTimelineEntryModel.fromJson)
                .toList()
          : const [],
      totals: totals,
      curbside: rawCurbside is Map<String, dynamic>
          ? CurbsideVehicleModel.fromJson(rawCurbside)
          : null,
    );
  }
}

class OrderStatusPollResult {
  const OrderStatusPollResult({
    required this.notModified,
    this.etag,
    this.invoiceNumber,
    this.status,
    this.label,
    this.stepIndex,
    this.steps = const [],
    this.pickupSlot,
    this.curbside,
    this.updatedAt,
    this.etaMinutes,
    this.statusMessage,
    this.driverName,
    this.driverVehicle,
    this.stopsAway,
    this.raw,
  });

  final bool notModified;
  final String? etag;
  final String? invoiceNumber;
  final String? status;
  final String? label;
  final int? stepIndex;
  final List<String> steps;
  final String? pickupSlot;
  final CurbsideVehicleModel? curbside;
  final String? updatedAt;
  final int? etaMinutes;
  final String? statusMessage;
  final String? driverName;
  final String? driverVehicle;
  final int? stopsAway;
  final Map<String, dynamic>? raw;
}

class OrderRefundModel {
  const OrderRefundModel({
    required this.status,
    this.amount = 0,
    this.method,
    this.reason,
    this.requestedAt,
    this.processedAt,
    this.items = const [],
  });

  final String status; // none | pending | processed | failed
  final double amount;
  final String? method;
  final String? reason;
  final String? requestedAt;
  final String? processedAt;
  final List<String> items;

  factory OrderRefundModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final parsedItems = <String>[];
    if (rawItems is List) {
      for (final e in rawItems) {
        if (e is Map<String, dynamic>) {
          parsedItems.add((e['name'] ?? e['title'] ?? 'Item').toString());
        } else if (e != null) {
          parsedItems.add(e.toString());
        }
      }
    }
    return OrderRefundModel(
      status: (json['status'] ?? 'none').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      method: json['method'] as String?,
      reason: json['reason'] as String?,
      requestedAt: json['requested_at'] as String?,
      processedAt: json['processed_at'] as String?,
      items: parsedItems,
    );
  }
}

class OrderPaymentModel {
  const OrderPaymentModel({
    required this.status,
    this.orderId,
    this.method,
    this.amount,
    this.canRetry = false,
    this.hppUrl,
  });

  final int? orderId;
  final String status;
  final String? method;
  final double? amount;
  final bool canRetry;
  final String? hppUrl;

  factory OrderPaymentModel.fromJson(Map<String, dynamic> json) {
    return OrderPaymentModel(
      orderId: (json['order_id'] as num?)?.toInt(),
      status: (json['status'] ?? 'unknown').toString(),
      method: json['method'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
      canRetry: (json['can_retry'] as bool?) ?? false,
      hppUrl: (json['hpp_url'] ?? json['payment_url'] ?? json['url']) as String?,
    );
  }
}

class ReorderLineModel {
  const ReorderLineModel({
    required this.name,
    this.productId,
    this.menuItemId,
    this.image,
    this.quantity = 1,
    this.quantityRequested,
    this.quantityPossible,
    this.oldPrice,
    this.newPrice,
    this.available = true,
    this.reason,
  });

  final int? productId;
  final int? menuItemId;
  final String name;
  final String? image;
  final double quantity;
  final double? quantityRequested;
  final double? quantityPossible;
  final double? oldPrice;
  final double? newPrice;
  final bool available;
  final String? reason;

  bool get priceChanged =>
      oldPrice != null && newPrice != null && oldPrice != newPrice;

  factory ReorderLineModel.fromJson(Map<String, dynamic> json) {
    final qtyReq = (json['quantity_requested'] as num?)?.toDouble();
    final qtyPoss = (json['quantity_possible'] as num?)?.toDouble();
    return ReorderLineModel(
      productId: (json['product_id'] as num?)?.toInt(),
      menuItemId: (json['menu_item_id'] as num?)?.toInt(),
      name: (json['name'] ?? json['title'] ?? 'Item').toString(),
      image: json['image'] as String?,
      quantity: (json['quantity'] as num?)?.toDouble() ?? qtyReq ?? 1,
      quantityRequested: qtyReq,
      quantityPossible: qtyPoss,
      oldPrice: (json['old_price'] ?? json['previous_price']) is num
          ? ((json['old_price'] ?? json['previous_price']) as num).toDouble()
          : null,
      newPrice: (json['new_price'] ?? json['current_price'] ?? json['price'])
              is num
          ? ((json['new_price'] ?? json['current_price'] ?? json['price'])
                    as num)
                .toDouble()
          : null,
      available: (json['available'] as bool?) ?? true,
      reason: json['reason'] as String?,
    );
  }
}

class ReorderPreviewModel {
  const ReorderPreviewModel({
    this.orderId,
    this.storeId,
    this.cartStoreMismatch = false,
    this.lines = const [],
    this.unavailableCount = 0,
    this.priceChangedCount = 0,
    this.estimatedSubtotal,
  });

  final int? orderId;
  final int? storeId;
  final bool cartStoreMismatch;
  final List<ReorderLineModel> lines;
  final int unavailableCount;
  final int priceChangedCount;
  final double? estimatedSubtotal;

  List<ReorderLineModel> get unavailableLines =>
      lines.where((l) => !l.available).toList();
  List<ReorderLineModel> get changedPriceLines =>
      lines.where((l) => l.available && l.priceChanged).toList();
  List<ReorderLineModel> get unchangedLines =>
      lines.where((l) => l.available && !l.priceChanged).toList();

  factory ReorderPreviewModel.fromJson(Map<String, dynamic> json) {
    final rawLines = json['items'] ?? json['lines'];
    final lines = <ReorderLineModel>[];
    if (rawLines is List) {
      lines.addAll(
        rawLines
            .whereType<Map<String, dynamic>>()
            .map(ReorderLineModel.fromJson),
      );
    }
    final rawUnavail = json['unavailable'] ?? json['unavailable_items'];
    if (lines.isEmpty && rawUnavail is List) {
      for (final u in rawUnavail.whereType<Map<String, dynamic>>()) {
        lines.add(
          ReorderLineModel.fromJson({...u, 'available': false}),
        );
      }
    }
    final rawAvail = json['available'] ?? json['available_items'];
    if (rawAvail is List) {
      for (final a in rawAvail.whereType<Map<String, dynamic>>()) {
        lines.add(
          ReorderLineModel.fromJson({...a, 'available': true}),
        );
      }
    }
    return ReorderPreviewModel(
      orderId: (json['order_id'] as num?)?.toInt(),
      storeId: (json['store_id'] as num?)?.toInt(),
      cartStoreMismatch: (json['cart_store_mismatch'] as bool?) ?? false,
      lines: lines,
      unavailableCount: lines.where((l) => !l.available).length,
      priceChangedCount:
          lines.where((l) => l.available && l.priceChanged).length,
      estimatedSubtotal:
          ((json['estimated_subtotal'] ?? json['subtotal']) as num?)
              ?.toDouble(),
    );
  }
}

class ReorderResultModel {
  const ReorderResultModel({
    this.addedCount = 0,
    this.skippedCount = 0,
    this.subtotal,
  });

  final int addedCount;
  final int skippedCount;
  final double? subtotal;

  factory ReorderResultModel.fromJson(Map<String, dynamic> json) {
    final rawAdded = json['added'] ?? json['added_items'];
    final rawSkipped = json['skipped'] ?? json['skipped_items'];
    final rawTotals = json['totals'];
    final subtotal = rawTotals is Map<String, dynamic>
        ? (rawTotals['subtotal'] as num?)?.toDouble()
        : (json['subtotal'] as num?)?.toDouble();
    return ReorderResultModel(
      addedCount:
          (json['added_count'] as num?)?.toInt() ??
          (rawAdded is List ? rawAdded.length : 0),
      skippedCount:
          (json['skipped_count'] as num?)?.toInt() ??
          (rawSkipped is List ? rawSkipped.length : 0),
      subtotal: subtotal,
    );
  }
}
