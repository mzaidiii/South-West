/// Store entity matching `openapi.yaml` (`GET /stores`, `GET /stores/{id}`, `POST /location/resolve`).
class StoreModel {
  const StoreModel({
    required this.id,
    required this.name,
    this.address,
    this.city,
    this.state,
    this.zip,
    this.latitude,
    this.longitude,
    this.phone,
    this.distanceKm,
    this.distanceMi,
    this.isOpenNow,
    this.opensAt,
    this.closesAt,
    this.pickupAvailable,
    this.deliveryAvailable,
    this.deliveryRadiusMiles,
    this.etaMinutesMin,
    this.etaMinutesMax,
    this.hours,
    this.groceryHours,
    this.kitchenHours,
    this.pickupHours,
    this.kitchenOpenNow,
    this.kitchenClosedToday,
    this.closedToday,
    this.holidayNote,
    this.minOrderAmount,
    this.smallOrderFee,
    this.freeDeliveryThreshold,
    this.expressDeliveryFee,
    this.serviceFee,
  });

  final int id;
  final String name;
  final String? address;
  final String? city;
  final String? state;
  final String? zip;
  final double? latitude;
  final double? longitude;
  final String? phone;
  final double? distanceKm;
  final double? distanceMi;
  final bool? isOpenNow;
  final String? opensAt;
  final String? closesAt;
  final bool? pickupAvailable;
  final bool? deliveryAvailable;
  final double? deliveryRadiusMiles;
  final int? etaMinutesMin;
  final int? etaMinutesMax;
  final Map<String, dynamic>? hours;
  final Map<String, dynamic>? groceryHours;
  final Map<String, dynamic>? kitchenHours;
  final Map<String, dynamic>? pickupHours;
  final bool? kitchenOpenNow;
  final bool? kitchenClosedToday;
  final bool? closedToday;
  final String? holidayNote;
  final double? minOrderAmount;
  final double? smallOrderFee;
  final double? freeDeliveryThreshold;
  final double? expressDeliveryFee;
  final double? serviceFee;

  String get formattedCityStateZip {
    final parts = <String>[];
    if (city != null && city!.trim().isNotEmpty) parts.add(city!.trim());
    final stateZip = [
      if (state != null && state!.trim().isNotEmpty) state!.trim(),
      if (zip != null && zip!.trim().isNotEmpty) zip!.trim(),
    ].join(' ');
    if (stateZip.isNotEmpty) parts.add(stateZip);
    return parts.join(', ');
  }

  factory StoreModel.fromJson(Map<String, dynamic> json) {
    double? toDouble(dynamic v) => v is num ? v.toDouble() : null;
    int? toInt(dynamic v) => v is num ? v.toInt() : null;
    Map<String, dynamic>? toMap(dynamic v) =>
        v is Map<String, dynamic> ? v : null;

    return StoreModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      address: json['address'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      zip: json['zip']?.toString(),
      latitude: toDouble(json['latitude']),
      longitude: toDouble(json['longitude']),
      phone: json['phone'] as String?,
      distanceKm: toDouble(json['distance_km']),
      distanceMi: toDouble(json['distance_mi']),
      isOpenNow: json['is_open_now'] as bool?,
      opensAt: json['opens_at'] as String?,
      closesAt: json['closes_at'] as String?,
      pickupAvailable: json['pickup_available'] as bool?,
      deliveryAvailable: json['delivery_available'] as bool?,
      deliveryRadiusMiles: toDouble(json['delivery_radius_miles']),
      etaMinutesMin: toInt(json['eta_minutes_min']),
      etaMinutesMax: toInt(json['eta_minutes_max']),
      hours: toMap(json['hours']),
      groceryHours: toMap(json['grocery_hours']),
      kitchenHours: toMap(json['kitchen_hours']),
      pickupHours: toMap(json['pickup_hours']),
      kitchenOpenNow: json['kitchen_open_now'] as bool?,
      kitchenClosedToday: json['kitchen_closed_today'] as bool?,
      closedToday: json['closed_today'] as bool?,
      holidayNote: json['holiday_note'] as String?,
      minOrderAmount: toDouble(json['min_order_amount']),
      smallOrderFee: toDouble(json['small_order_fee']),
      freeDeliveryThreshold: toDouble(json['free_delivery_threshold']),
      expressDeliveryFee: toDouble(json['express_delivery_fee']),
      serviceFee: toDouble(json['service_fee']),
    );
  }
}

/// Response payload of `POST /location/resolve`.
class LocationResolveModel {
  const LocationResolveModel({
    required this.store,
    required this.distanceKm,
    this.distanceMi,
    this.deliveryRadiusMi,
    required this.deliveryAvailable,
  });

  final StoreModel? store;
  final double? distanceKm;
  final double? distanceMi;
  final double? deliveryRadiusMi;
  final bool deliveryAvailable;

  factory LocationResolveModel.fromJson(Map<String, dynamic> json) {
    final storeJson = json['store'];
    return LocationResolveModel(
      store: storeJson is Map<String, dynamic>
          ? StoreModel.fromJson(storeJson)
          : null,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      distanceMi: (json['distance_mi'] as num?)?.toDouble(),
      deliveryRadiusMi: (json['delivery_radius_mi'] as num?)?.toDouble(),
      deliveryAvailable: (json['delivery_available'] as bool?) ?? false,
    );
  }
}

/// Single pickup or catering slot matching `PickupSlot` in `openapi.yaml`.
class TimeSlotModel {
  const TimeSlotModel({
    required this.start,
    required this.end,
    required this.available,
    this.remaining,
  });

  final String start;
  final String end;
  final bool available;
  final int? remaining;

  factory TimeSlotModel.fromJson(Map<String, dynamic> json) {
    return TimeSlotModel(
      start: (json['start'] as String?) ?? '',
      end: (json['end'] as String?) ?? '',
      available: (json['available'] as bool?) ?? false,
      remaining: (json['remaining'] as num?)?.toInt(),
    );
  }
}

/// Response payload of `GET /stores/{id}/pickup-slots` and `/catering-slots`.
class StoreSlotsResponseModel {
  const StoreSlotsResponseModel({
    required this.date,
    required this.slots,
    this.closedReason,
    this.dailyRemaining,
  });

  final String date;
  final String? closedReason;
  final int? dailyRemaining;
  final List<TimeSlotModel> slots;

  factory StoreSlotsResponseModel.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    return StoreSlotsResponseModel(
      date: (json['date'] as String?) ?? '',
      closedReason: json['closed_reason'] as String?,
      dailyRemaining: (json['daily_remaining'] as num?)?.toInt(),
      slots: rawSlots is List
          ? rawSlots
              .whereType<Map<String, dynamic>>()
              .map(TimeSlotModel.fromJson)
              .toList()
          : const [],
    );
  }
}
