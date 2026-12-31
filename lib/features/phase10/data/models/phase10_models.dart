/// Phase 10 models for Notifications & Notification Preferences matching
/// `openapi.yaml` v1.14.0.
library;

class AppNotificationModel {
  const AppNotificationModel({
    required this.id,
    required this.title,
    required this.body,
    this.category = 'general',
    this.isRead = false,
    this.createdAt,
    this.orderId,
    this.actionType,
    this.itemId,
  });

  final int id;
  final String title;
  final String body;
  final String category; // orders | promotions | stock_alerts | support | general
  final bool isRead;
  final String? createdAt;
  final int? orderId;
  final String? actionType;
  final int? itemId;

  bool get isOrderRelated =>
      category.toLowerCase().contains('order') ||
      orderId != null ||
      title.toLowerCase().contains('order') ||
      title.toLowerCase().contains('substitution');

  bool get isPromoRelated =>
      category.toLowerCase().contains('promo') ||
      category.toLowerCase().contains('offer') ||
      category.toLowerCase().contains('coupon') ||
      title.toLowerCase().contains('off') ||
      title.toLowerCase().contains('special');

  bool get isSubstitutionAction =>
      title.toLowerCase().contains('substitution') ||
      (actionType?.toLowerCase().contains('substitution') ?? false);

  AppNotificationModel copyWith({bool? isRead}) {
    return AppNotificationModel(
      id: id,
      title: title,
      body: body,
      category: category,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      orderId: orderId,
      actionType: actionType,
      itemId: itemId,
    );
  }

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final readAt = json['read_at'];
    final explicitRead = json['is_read'] ?? json['read'];
    final isRead = explicitRead is bool ? explicitRead : (readAt != null);

    return AppNotificationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? dataMap['title'] ?? 'Notification').toString(),
      body: (json['body'] ?? json['message'] ?? dataMap['body'] ?? '').toString(),
      category: (json['category'] ?? json['type'] ?? dataMap['type'] ?? 'general')
          .toString(),
      isRead: isRead,
      createdAt: (json['created_at'] ?? json['sent_at']) as String?,
      orderId: ((json['order_id'] ?? dataMap['order_id']) as num?)?.toInt(),
      actionType: (json['action_type'] ?? dataMap['action_type']) as String?,
      itemId: ((json['item_id'] ?? dataMap['item_id']) as num?)?.toInt(),
    );
  }
}

class NotificationPreferencesModel {
  const NotificationPreferencesModel({
    this.orderUpdates = true,
    this.promotions = true,
    this.stockAlerts = true,
    this.support = true,
  });

  final bool orderUpdates;
  final bool promotions;
  final bool stockAlerts;
  final bool support;

  NotificationPreferencesModel copyWith({
    bool? orderUpdates,
    bool? promotions,
    bool? stockAlerts,
    bool? support,
  }) {
    return NotificationPreferencesModel(
      orderUpdates: orderUpdates ?? this.orderUpdates,
      promotions: promotions ?? this.promotions,
      stockAlerts: stockAlerts ?? this.stockAlerts,
      support: support ?? this.support,
    );
  }

  Map<String, dynamic> toJson() => {
    'order_updates': orderUpdates,
    'promotions': promotions,
    'stock_alerts': stockAlerts,
    'support': support,
  };

  factory NotificationPreferencesModel.fromJson(Map<String, dynamic> json) {
    return NotificationPreferencesModel(
      orderUpdates: (json['order_updates'] as bool?) ?? true,
      promotions: (json['promotions'] as bool?) ?? true,
      stockAlerts: (json['stock_alerts'] as bool?) ?? true,
      support: (json['support'] as bool?) ?? true,
    );
  }
}
