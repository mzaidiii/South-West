/// Phase 9 models for Favorites, Recently Viewed, Stock Alerts, and Shopping
/// Lists matching `openapi.yaml` v1.14.0.
library;

class FavoriteItemModel {
  const FavoriteItemModel({
    required this.itemType,
    required this.itemId,
    required this.name,
    this.favoriteId,
    this.sizeLabel,
    this.price,
    this.previousPrice,
    this.image,
    this.inStock = true,
    this.soldOut = false,
  });

  final int? favoriteId;
  final String itemType; // product | menu_item
  final int itemId;
  final String name;
  final String? sizeLabel;
  final double? price;
  final double? previousPrice;
  final String? image;
  final bool inStock;
  final bool soldOut;

  bool get priceChanged =>
      price != null && previousPrice != null && price != previousPrice;
  bool get isAvailable => inStock && !soldOut;

  factory FavoriteItemModel.fromJson(Map<String, dynamic> json) {
    final prod = json['product'] is Map<String, dynamic>
        ? json['product'] as Map<String, dynamic>
        : (json['item'] is Map<String, dynamic>
              ? json['item'] as Map<String, dynamic>
              : null);
    final rawType = (json['item_type'] ?? 'product').toString();
    final itemId =
        ((json['item_id'] ?? json['product_id'] ?? prod?['id'] ?? json['id'])
                as num?)
            ?.toInt() ??
        0;
    final price =
        ((json['price'] ?? prod?['price'] ?? prod?['effective_price']) as num?)
            ?.toDouble();
    final prev =
        ((json['previous_price'] ?? json['saved_price']) as num?)?.toDouble();
    final soldOut = (json['sold_out'] ?? prod?['sold_out']) as bool? ?? false;
    final rawStock = json['in_stock'] ?? prod?['in_stock'];
    final inStock = rawStock is bool ? rawStock : !soldOut;

    return FavoriteItemModel(
      favoriteId: (json['id'] as num?)?.toInt(),
      itemType: rawType,
      itemId: itemId,
      name: (json['name'] ?? prod?['name'] ?? 'Item').toString(),
      sizeLabel: (json['size_label'] ?? json['unit'] ?? prod?['unit'])
          ?.toString(),
      price: price,
      previousPrice: prev,
      image: (json['image'] ?? prod?['image']) as String?,
      inStock: inStock,
      soldOut: soldOut,
    );
  }
}

class RecentlyViewedItemModel {
  const RecentlyViewedItemModel({
    required this.itemId,
    required this.name,
    this.itemType = 'product',
    this.price,
    this.previousPrice,
    this.image,
    this.inStock = true,
    this.soldOut = false,
  });

  final String itemType;
  final int itemId;
  final String name;
  final double? price;
  final double? previousPrice;
  final String? image;
  final bool inStock;
  final bool soldOut;

  bool get isAvailable => inStock && !soldOut;
  bool get priceDropped =>
      price != null && previousPrice != null && price! < previousPrice!;
  bool get priceIncreased =>
      price != null && previousPrice != null && price! > previousPrice!;

  factory RecentlyViewedItemModel.fromJson(Map<String, dynamic> json) {
    final prod = json['product'] is Map<String, dynamic>
        ? json['product'] as Map<String, dynamic>
        : (json['item'] is Map<String, dynamic>
              ? json['item'] as Map<String, dynamic>
              : null);
    final soldOut = (json['sold_out'] ?? prod?['sold_out']) as bool? ?? false;
    final rawStock = json['in_stock'] ?? prod?['in_stock'];
    return RecentlyViewedItemModel(
      itemType: (json['item_type'] ?? 'product').toString(),
      itemId:
          ((json['item_id'] ?? json['product_id'] ?? prod?['id'] ?? json['id'])
                  as num?)
              ?.toInt() ??
          0,
      name: (json['name'] ?? prod?['name'] ?? 'Product').toString(),
      price: ((json['price'] ?? prod?['price']) as num?)?.toDouble(),
      previousPrice:
          ((json['previous_price'] ?? json['last_price']) as num?)?.toDouble(),
      image: (json['image'] ?? prod?['image']) as String?,
      inStock: rawStock is bool ? rawStock : !soldOut,
      soldOut: soldOut,
    );
  }
}

class StockAlertModel {
  const StockAlertModel({
    required this.id,
    required this.productId,
    required this.storeId,
    required this.productName,
    this.storeName,
    this.image,
    this.status,
    this.createdAt,
  });

  final int id;
  final int productId;
  final int storeId;
  final String productName;
  final String? storeName;
  final String? image;
  final String? status;
  final String? createdAt;

  factory StockAlertModel.fromJson(Map<String, dynamic> json) {
    final prod = json['product'] is Map<String, dynamic>
        ? json['product'] as Map<String, dynamic>
        : null;
    final store = json['store'] is Map<String, dynamic>
        ? json['store'] as Map<String, dynamic>
        : null;
    return StockAlertModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: ((json['product_id'] ?? prod?['id']) as num?)?.toInt() ?? 0,
      storeId: ((json['store_id'] ?? store?['id']) as num?)?.toInt() ?? 0,
      productName: (json['product_name'] ?? prod?['name'] ?? 'Product')
          .toString(),
      storeName: (json['store_name'] ?? store?['name']) as String?,
      image: (json['image'] ?? prod?['image']) as String?,
      status: json['status'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}

class ShoppingListItemModel {
  const ShoppingListItemModel({
    required this.id,
    required this.productId,
    required this.name,
    this.quantity = 1,
    this.note,
    this.price,
    this.image,
    this.inStock = true,
  });

  final int id;
  final int productId;
  final String name;
  final double quantity;
  final String? note;
  final double? price;
  final String? image;
  final bool inStock;

  factory ShoppingListItemModel.fromJson(Map<String, dynamic> json) {
    final prod = json['product'] is Map<String, dynamic>
        ? json['product'] as Map<String, dynamic>
        : null;
    final rawStock = json['in_stock'] ?? prod?['in_stock'];
    final soldOut = (json['sold_out'] ?? prod?['sold_out']) as bool? ?? false;
    return ShoppingListItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: ((json['product_id'] ?? prod?['id']) as num?)?.toInt() ?? 0,
      name: (json['name'] ?? prod?['name'] ?? 'Item').toString(),
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1,
      note: json['note'] as String?,
      price: ((json['price'] ?? prod?['price']) as num?)?.toDouble(),
      image: (json['image'] ?? prod?['image']) as String?,
      inStock: rawStock is bool ? rawStock : !soldOut,
    );
  }
}

class ShoppingListModel {
  const ShoppingListModel({
    required this.id,
    required this.name,
    this.itemsCount,
    this.repeatEveryDays,
    this.updatedAt,
    this.items = const [],
  });

  final int id;
  final String name;
  final int? itemsCount;
  final int? repeatEveryDays; // 7 | 14 | 30
  final String? updatedAt;
  final List<ShoppingListItemModel> items;

  int get displayCount => itemsCount ?? items.length;

  factory ShoppingListModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return ShoppingListModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? 'Shopping List').toString(),
      itemsCount: (json['items_count'] as num?)?.toInt(),
      repeatEveryDays: (json['repeat_every_days'] as num?)?.toInt(),
      updatedAt: json['updated_at'] as String?,
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(ShoppingListItemModel.fromJson)
                .toList()
          : const [],
    );
  }
}

class BulkAddToCartResult {
  const BulkAddToCartResult({this.addedCount = 0, this.skippedCount = 0});

  final int addedCount;
  final int skippedCount;

  factory BulkAddToCartResult.fromJson(Map<String, dynamic> json) {
    final rawAdded = json['added'] ?? json['added_items'];
    final rawSkipped = json['skipped'] ?? json['skipped_items'];
    return BulkAddToCartResult(
      addedCount:
          (json['added_count'] as num?)?.toInt() ??
          (rawAdded is List ? rawAdded.length : 0),
      skippedCount:
          (json['skipped_count'] as num?)?.toInt() ??
          (rawSkipped is List ? rawSkipped.length : 0),
    );
  }
}
