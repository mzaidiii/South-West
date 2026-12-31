/// Category entity matching `GET /categories` and `GET /home`.
class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    this.code,
    this.image,
    this.itemCount,
  });

  final int id;
  final String name;
  final String? code;
  final String? image;
  final int? itemCount;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      code: json['code'] as String?,
      image: json['image'] as String?,
      itemCount: (json['item_count'] as num?)?.toInt(),
    );
  }
}

/// Structured product rating matching live API `rating: { "average": null, "count": 0 }`.
/// Also handles legacy numeric or null payloads defensively.
class ProductRatingModel {
  const ProductRatingModel({this.average, this.count = 0});

  final double? average;
  final int count;

  bool get hasRating => average != null && count > 0;

  static ProductRatingModel? fromDynamic(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final avg = (raw['average'] as num?)?.toDouble();
      final count = (raw['count'] as num?)?.toInt() ?? 0;
      return ProductRatingModel(average: avg, count: count);
    }
    if (raw is num) {
      return ProductRatingModel(average: raw.toDouble(), count: 1);
    }
    return null;
  }
}

/// Unified product / kitchen-menu item model matching `GET /categories/{id}/products`,
/// `GET /products/{id}`, `GET /search`, `GET /kitchen-menu`, and `GET /home`.
class ProductItemModel {
  const ProductItemModel({
    required this.id,
    required this.name,
    required this.price,
    this.type = 'product',
    this.description,
    this.brand,
    this.dietary = const [],
    this.unit,
    this.sizeLabel,
    this.images = const [],
    this.categoryId,
    this.categoryName,
    this.subcategoryName,
    this.compareAtPrice,
    this.onSale = false,
    this.available = true,
    this.taxable = false,
    this.binLocation,
    this.alertSet = false,
    this.limit,
    this.rating,
    this.prepMinutesMin,
    this.prepMinutesMax,
    this.soldOut = false,
  });

  final int id;
  final String type; // 'product' | 'menu_item'
  final String name;
  final String? description;
  final String? brand;
  final List<String> dietary;
  final String? unit;
  final String? sizeLabel;
  final List<String> images;
  final int? categoryId;
  final String? categoryName;
  final String? subcategoryName;
  final double price;
  final double? compareAtPrice;
  final bool onSale;
  final bool available;
  final bool taxable;
  final String? binLocation;
  final bool alertSet;
  final int? limit;
  final ProductRatingModel? rating;
  final int? prepMinutesMin;
  final int? prepMinutesMax;
  final bool soldOut;

  bool get isMenuItem => type == 'menu_item';
  bool get isOrderable => available && !soldOut;
  bool get hasRating => rating?.hasRating == true;
  String? get primaryImage => images.isNotEmpty ? images.first : null;

  String get displaySubtitle {
    if (prepMinutesMin != null && prepMinutesMax != null) {
      return '$prepMinutesMin\u2013$prepMinutesMax min';
    }
    if (sizeLabel != null && sizeLabel!.trim().isNotEmpty) {
      return sizeLabel!.trim();
    }
    if (unit != null && unit!.trim().isNotEmpty) {
      return unit!.trim();
    }
    return '';
  }

  factory ProductItemModel.fromJson(Map<String, dynamic> json) {
    final imagesList = <String>[];
    final rawImages = json['images'];
    if (rawImages is List) {
      for (final img in rawImages) {
        if (img is String && img.isNotEmpty) imagesList.add(img);
      }
    } else if (json['image'] is String && (json['image'] as String).isNotEmpty) {
      imagesList.add(json['image'] as String);
    }

    final cat = json['category'];
    final sub = json['subcategory'];
    final isSoldOut = (json['sold_out'] as bool?) ?? false;
    final rawType = (json['type'] as String?) ??
        (json.containsKey('prep_minutes_min') ? 'menu_item' : 'product');

    final rawDietary = json['dietary'];
    final dietaryList = rawDietary is List
        ? rawDietary
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];
    final rawBrand = json['brand']?.toString().trim();

    return ProductItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: rawType,
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
      brand: (rawBrand != null && rawBrand.isNotEmpty) ? rawBrand : null,
      dietary: dietaryList,
      unit: json['unit'] as String?,
      sizeLabel: json['size_label'] as String?,
      images: imagesList,
      categoryId: cat is Map<String, dynamic>
          ? (cat['id'] as num?)?.toInt()
          : null,
      categoryName: cat is Map<String, dynamic> ? cat['name'] as String? : null,
      subcategoryName: sub is Map<String, dynamic>
          ? sub['name'] as String?
          : null,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      compareAtPrice: (json['compare_at_price'] as num?)?.toDouble(),
      onSale: (json['on_sale'] as bool?) ?? false,
      available:
          (json['available'] as bool?) ??
          (json['orderable'] as bool?) ??
          !isSoldOut,
      taxable: (json['taxable'] as bool?) ?? false,
      binLocation: json['bin_location'] as String?,
      alertSet: (json['alert_set'] as bool?) ?? false,
      limit: (json['limit'] as num?)?.toInt(),
      rating: ProductRatingModel.fromDynamic(json['rating']),
      prepMinutesMin: (json['prep_minutes_min'] as num?)?.toInt(),
      prepMinutesMax: (json['prep_minutes_max'] as num?)?.toInt(),
      soldOut: isSoldOut,
    );
  }
}

/// Banner model inside `GET /home`.
class HomeBannerModel {
  const HomeBannerModel({
    required this.title,
    this.subtitle,
    this.image,
    this.ctaLabel,
  });

  final String title;
  final String? subtitle;
  final String? image;
  final String? ctaLabel;

  factory HomeBannerModel.fromJson(Map<String, dynamic> json) {
    return HomeBannerModel(
      title: (json['title'] as String?) ?? '',
      subtitle: json['subtitle'] as String?,
      image: json['image'] as String?,
      ctaLabel: json['cta_label'] as String? ?? json['button_text'] as String?,
    );
  }
}

/// Payload of `GET /home?store_id=<id>&mode=<delivery|pickup>`.
class HomePayloadModel {
  const HomePayloadModel({
    this.banners = const [],
    this.categories = const [],
    this.kitchenMenu = const [],
    this.popularProducts = const [],
    this.recentlyBought = const [],
    this.mode = 'delivery',
    this.etaMinutesMin,
    this.etaMinutesMax,
    this.pickupAvailable = true,
    this.deliveryAvailable = true,
    this.deliveryRadiusMiles,
  });

  final List<HomeBannerModel> banners;
  final List<CategoryModel> categories;
  final List<ProductItemModel> kitchenMenu;
  final List<ProductItemModel> popularProducts;
  final List<ProductItemModel> recentlyBought;
  final String mode;
  final int? etaMinutesMin;
  final int? etaMinutesMax;
  final bool pickupAvailable;
  final bool deliveryAvailable;
  final double? deliveryRadiusMiles;

  String? get etaText {
    if (etaMinutesMin != null && etaMinutesMax != null) {
      return '$etaMinutesMin\u2013$etaMinutesMax min';
    }
    return null;
  }

  factory HomePayloadModel.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(
      dynamic raw,
      T Function(Map<String, dynamic>) mapper,
    ) {
      if (raw is! List) return const [];
      return raw.whereType<Map<String, dynamic>>().map(mapper).toList();
    }

    final fulfillment = json['fulfillment'];
    final fMap = fulfillment is Map<String, dynamic> ? fulfillment : null;

    return HomePayloadModel(
      banners: parseList(json['banners'], HomeBannerModel.fromJson),
      categories: parseList(json['categories'], CategoryModel.fromJson),
      kitchenMenu: parseList(json['kitchen_menu'], ProductItemModel.fromJson),
      popularProducts: parseList(
        json['popular_products'],
        ProductItemModel.fromJson,
      ),
      recentlyBought: parseList(
        json['recently_bought'],
        ProductItemModel.fromJson,
      ),
      mode: (json['mode'] as String?) ?? 'delivery',
      etaMinutesMin: (json['eta_minutes_min'] as num?)?.toInt(),
      etaMinutesMax: (json['eta_minutes_max'] as num?)?.toInt(),
      pickupAvailable: (fMap?['pickup_available'] as bool?) ?? true,
      deliveryAvailable: (fMap?['delivery_available'] as bool?) ?? true,
      deliveryRadiusMiles:
          (fMap?['delivery_radius_miles'] as num?)?.toDouble(),
    );
  }
}

/// Autocomplete item returned by `GET /search/suggest`.
class SearchSuggestionModel {
  const SearchSuggestionModel({required this.id, required this.name});

  final int id;
  final String name;

  factory SearchSuggestionModel.fromJson(Map<String, dynamic> json) {
    return SearchSuggestionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
    );
  }
}

/// Search / category filter state matching backend-supported parameters.
/// Note: Dietary & Brand chips shown in Figma `245:4159` have no backend query
/// parameters in `openapi.yaml` (logged in `PROJECT_DOC.md`).
class CatalogFilters {
  const CatalogFilters({
    this.sort = 'relevance',
    this.inStock = false,
    this.onSale = false,
    this.minPrice,
    this.maxPrice,
    this.categoryId,
    this.selectedPriceBand,
  });

  final String sort; // relevance | price_asc | price_desc | name
  final bool inStock;
  final bool onSale;
  final double? minPrice;
  final double? maxPrice;
  final int? categoryId;
  final String? selectedPriceBand;

  int get activeCount {
    int c = 0;
    if (inStock) c++;
    if (onSale) c++;
    if (minPrice != null || maxPrice != null) c++;
    if (categoryId != null) c++;
    if (sort != 'relevance') c++;
    return c;
  }

  CatalogFilters copyWith({
    String? sort,
    bool? inStock,
    bool? onSale,
    double? minPrice,
    double? maxPrice,
    bool clearPrice = false,
    int? categoryId,
    bool clearCategory = false,
    String? selectedPriceBand,
  }) {
    return CatalogFilters(
      sort: sort ?? this.sort,
      inStock: inStock ?? this.inStock,
      onSale: onSale ?? this.onSale,
      minPrice: clearPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearPrice ? null : (maxPrice ?? this.maxPrice),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      selectedPriceBand: clearPrice
          ? null
          : (selectedPriceBand ?? this.selectedPriceBand),
    );
  }
}
