/// Phase 5 models matching live Railway responses and `openapi.yaml`:
/// - `GET /kitchen-menu` & `GET /kitchen-menu/categories`
/// - `GET /catering/products`
/// - `GET /recipes` & `GET /recipes/{slug}`
library;

import '../../../catalog/data/models/catalog_models.dart';

class KitchenCategoryModel {
  const KitchenCategoryModel({
    required this.id,
    required this.name,
    this.itemCount = 0,
  });

  final int id;
  final String name;
  final int itemCount;

  factory KitchenCategoryModel.fromJson(Map<String, dynamic> json) {
    return KitchenCategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      itemCount: (json['item_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class MenuOptionItemModel {
  const MenuOptionItemModel({
    required this.id,
    required this.name,
    this.priceDelta = 0,
    this.sortOrder = 0,
  });

  final int id;
  final String name;
  final double priceDelta;
  final int sortOrder;

  factory MenuOptionItemModel.fromJson(Map<String, dynamic> json) {
    return MenuOptionItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      priceDelta:
          ((json['price_delta'] ?? json['extra_price'] ?? json['price']) as num?)
              ?.toDouble() ??
          0,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class MenuItemOptionGroupModel {
  const MenuItemOptionGroupModel({
    required this.id,
    required this.name,
    this.isRequired = false,
    this.maxSelect,
    this.sortOrder = 0,
    this.options = const [],
  });

  final int id;
  final String name;
  final bool isRequired;
  final int? maxSelect;
  final int sortOrder;
  final List<MenuOptionItemModel> options;

  bool get isMultiSelect => maxSelect == null ? !isRequired : maxSelect! > 1;

  factory MenuItemOptionGroupModel.fromJson(Map<String, dynamic> json) {
    final rawOpts = json['options'];
    final opts = rawOpts is List
        ? rawOpts
              .whereType<Map<String, dynamic>>()
              .map(MenuOptionItemModel.fromJson)
              .toList()
        : const <MenuOptionItemModel>[];
    opts.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return MenuItemOptionGroupModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      isRequired: (json['is_required'] as bool?) ?? false,
      maxSelect: (json['max_select'] as num?)?.toInt(),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      options: opts,
    );
  }
}

class KitchenMenuItemModel {
  const KitchenMenuItemModel({
    required this.id,
    required this.name,
    required this.price,
    this.description,
    this.categoryId,
    this.categoryName,
    this.image,
    this.prepMinutesMin,
    this.prepMinutesMax,
    this.soldOut = false,
    this.orderable = true,
    this.taxable = false,
    this.allowsExtraProtein = false,
    this.minProteins = 0,
    this.maxProteins = 0,
    this.proteinOptions = const [],
    this.optionGroups = const [],
  });

  final int id;
  final String name;
  final String? description;
  final int? categoryId;
  final String? categoryName;
  final String? image;
  final double price;
  final int? prepMinutesMin;
  final int? prepMinutesMax;
  final bool soldOut;
  final bool orderable;
  final bool taxable;
  final bool allowsExtraProtein;
  final int minProteins;
  final int maxProteins;
  final List<MenuOptionItemModel> proteinOptions;
  final List<MenuItemOptionGroupModel> optionGroups;

  String? get prepTimeLabel {
    if (prepMinutesMin != null && prepMinutesMax != null) {
      return 'Approx. $prepMinutesMin\u2013$prepMinutesMax min prep';
    }
    if (prepMinutesMin != null) return 'Approx. $prepMinutesMin min prep';
    if (prepMinutesMax != null) return 'Approx. $prepMinutesMax min prep';
    return null;
  }

  factory KitchenMenuItemModel.fromJson(Map<String, dynamic> json) {
    final cat = json['category'];
    final rawProteins = json['protein_options'];
    final rawGroups = json['option_groups'];
    final groups = rawGroups is List
        ? rawGroups
              .whereType<Map<String, dynamic>>()
              .map(MenuItemOptionGroupModel.fromJson)
              .toList()
        : const <MenuItemOptionGroupModel>[];
    groups.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return KitchenMenuItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
      categoryId: cat is Map<String, dynamic>
          ? (cat['id'] as num?)?.toInt()
          : null,
      categoryName: cat is Map<String, dynamic>
          ? cat['name'] as String?
          : null,
      image: json['image'] as String?,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      prepMinutesMin: (json['prep_minutes_min'] as num?)?.toInt(),
      prepMinutesMax: (json['prep_minutes_max'] as num?)?.toInt(),
      soldOut: (json['sold_out'] as bool?) ?? false,
      orderable: (json['orderable'] as bool?) ?? true,
      taxable: (json['taxable'] as bool?) ?? false,
      allowsExtraProtein: (json['allows_extra_protein'] as bool?) ?? false,
      minProteins: (json['min_proteins'] as num?)?.toInt() ?? 0,
      maxProteins: (json['max_proteins'] as num?)?.toInt() ?? 0,
      proteinOptions: rawProteins is List
          ? rawProteins
                .whereType<Map<String, dynamic>>()
                .map(MenuOptionItemModel.fromJson)
                .toList()
          : const [],
      optionGroups: groups,
    );
  }
}

class KitchenMenuResponseModel {
  const KitchenMenuResponseModel({
    required this.items,
    this.kitchenOpen = true,
    this.kitchenOpensAt,
    this.kitchenClosesAt,
    this.globalProteinOptions = const [],
  });

  final List<KitchenMenuItemModel> items;
  final bool kitchenOpen;
  final String? kitchenOpensAt;
  final String? kitchenClosesAt;
  final List<MenuOptionItemModel> globalProteinOptions;

  factory KitchenMenuResponseModel.fromJson(Map<String, dynamic> envelope) {
    final data = envelope['data'];
    final meta = envelope['meta'];
    final metaMap = meta is Map<String, dynamic> ? meta : const <String, dynamic>{};
    final rawProteins = metaMap['protein_options'];
    return KitchenMenuResponseModel(
      items: data is List
          ? data
                .whereType<Map<String, dynamic>>()
                .map(KitchenMenuItemModel.fromJson)
                .toList()
          : const [],
      kitchenOpen: (metaMap['kitchen_open'] as bool?) ?? true,
      kitchenOpensAt: metaMap['kitchen_opens_at'] as String?,
      kitchenClosesAt: metaMap['kitchen_closes_at'] as String?,
      globalProteinOptions: rawProteins is List
          ? rawProteins
                .whereType<Map<String, dynamic>>()
                .map(MenuOptionItemModel.fromJson)
                .toList()
          : const [],
    );
  }
}

/// Serving size entry returned inside `GET /catering/products` `serving_sizes[]`.
class CateringServingSizeModel {
  const CateringServingSizeModel({
    required this.label,
    required this.price,
    this.servesMin,
    this.servesMax,
  });

  final String label;
  final int? servesMin;
  final int? servesMax;
  final double price;

  String get displaySubtitle {
    if (servesMin != null && servesMax != null) {
      return 'Serves $servesMin\u2013$servesMax';
    }
    if (servesMin != null) return 'Serves $servesMin+';
    if (servesMax != null) return 'Serves up to $servesMax';
    return '';
  }

  factory CateringServingSizeModel.fromJson(Map<String, dynamic> json) {
    return CateringServingSizeModel(
      label: (json['label'] ?? 'Standard tray').toString(),
      servesMin: (json['serves_min'] as num?)?.toInt(),
      servesMax: (json['serves_max'] as num?)?.toInt(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Catering product matching live `GET /catering/products` (2026-12-31).
class CateringProductModel {
  const CateringProductModel({
    required this.id,
    required this.name,
    required this.price,
    this.description,
    this.category,
    this.image,
    this.images = const [],
    this.servingSizes = const [],
    this.servesMin,
    this.servesMax,
    this.minOrderQuantity = 1,
    this.customizable = false,
    this.optionGroups = const [],
    this.dietary = const [],
    this.compareAtPrice,
    this.rating,
    this.cateringOnly = false,
    this.advanceNoticeDays = 7,
  });

  final int id;
  final String name;
  final String? description;
  final String? category;
  final double price;
  final String? image;
  final List<String> images;
  final List<CateringServingSizeModel> servingSizes;
  final int? servesMin;
  final int? servesMax;
  final int minOrderQuantity;
  final bool customizable;
  final List<MenuItemOptionGroupModel> optionGroups;
  final List<String> dietary;
  final double? compareAtPrice;
  final ProductRatingModel? rating;
  final bool cateringOnly;
  final int advanceNoticeDays;

  String? get primaryImage =>
      images.isNotEmpty ? images.first : (image != null && image!.isNotEmpty ? image : null);

  bool get hasRating => rating?.hasRating == true;

  String? get servesLabel {
    if (servesMin != null && servesMax != null) {
      return 'Serves $servesMin\u2013$servesMax';
    }
    if (servesMin != null) return 'Serves $servesMin+';
    if (servesMax != null) return 'Serves up to $servesMax';
    return null;
  }

  factory CateringProductModel.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'];
    final imageList = <String>[];
    if (rawImages is List) {
      for (final img in rawImages) {
        if (img is String && img.isNotEmpty) imageList.add(img);
      }
    }
    final singleImg = json['image'] as String?;
    if (imageList.isEmpty && singleImg != null && singleImg.isNotEmpty) {
      imageList.add(singleImg);
    }

    final rawCategory = json['category'];
    String? categoryName;
    if (rawCategory is String && rawCategory.trim().isNotEmpty) {
      categoryName = rawCategory.trim();
    } else if (rawCategory is Map<String, dynamic>) {
      final n = rawCategory['name']?.toString().trim();
      if (n != null && n.isNotEmpty) categoryName = n;
    }

    final rawSizes = json['serving_sizes'];
    final sizesList = rawSizes is List
        ? rawSizes
              .whereType<Map<String, dynamic>>()
              .map(CateringServingSizeModel.fromJson)
              .toList()
        : const <CateringServingSizeModel>[];

    final rawGroups = json['option_groups'];
    final groups = rawGroups is List
        ? rawGroups
              .whereType<Map<String, dynamic>>()
              .map(MenuItemOptionGroupModel.fromJson)
              .toList()
        : const <MenuItemOptionGroupModel>[];
    groups.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final rawDietary = json['dietary'];
    final dietaryList = rawDietary is List
        ? rawDietary
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];

    final minQty = (json['min_order_quantity'] as num?)?.toInt() ?? 1;

    return CateringProductModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
      category: categoryName,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      image: singleImg ?? (imageList.isNotEmpty ? imageList.first : null),
      images: imageList,
      servingSizes: sizesList,
      servesMin: (json['serves_min'] as num?)?.toInt(),
      servesMax: (json['serves_max'] as num?)?.toInt(),
      minOrderQuantity: minQty < 1 ? 1 : minQty,
      customizable: (json['customizable'] as bool?) ?? false,
      optionGroups: groups,
      dietary: dietaryList,
      compareAtPrice: (json['compare_at_price'] as num?)?.toDouble(),
      rating: ProductRatingModel.fromDynamic(json['rating']),
      cateringOnly: (json['catering_only'] as bool?) ?? false,
      advanceNoticeDays: (json['advance_notice_days'] as num?)?.toInt() ?? 7,
    );
  }
}

/// Selected catering date & time slot passed back from the Date & Time Picker.
class CateringScheduleSelection {
  const CateringScheduleSelection({
    required this.date,
    required this.slotStart,
    required this.slotEnd,
  });

  final DateTime date;
  final String slotStart;
  final String slotEnd;
}

/// Recipe ingredient model matching backend sample `GET /recipes/{slug}`
/// (`{ id, product_id, label, quantity_text }`). No `substitutes` field
/// exists in the API today (2026-12-30).
class RecipeIngredientModel {
  const RecipeIngredientModel({
    required this.id,
    required this.name,
    this.productId,
    this.quantityLabel,
    this.price,
    this.image,
    this.inStock = true,
    this.substitutes = const [],
  });

  final int id;
  final int? productId;
  final String name;
  final String? quantityLabel;
  final double? price;
  final String? image;
  final bool inStock;
  final List<RecipeIngredientModel> substitutes;

  factory RecipeIngredientModel.fromJson(Map<String, dynamic> json) {
    final rawSubs = json['substitutes'];
    final qty =
        json['quantity_text'] ??
        json['quantity_label'] ??
        json['quantity'] ??
        json['amount'];
    final avail = json['in_stock'] ?? json['available'];
    return RecipeIngredientModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt(),
      name: (json['label'] ?? json['name'] ?? json['product_name'] ?? '')
          .toString(),
      quantityLabel: qty?.toString(),
      price: (json['price'] as num?)?.toDouble(),
      image: json['image'] as String?,
      inStock: avail is bool ? avail : true,
      substitutes: rawSubs is List
          ? rawSubs
                .whereType<Map<String, dynamic>>()
                .map(RecipeIngredientModel.fromJson)
                .toList()
          : const [],
    );
  }
}

class RecipeModel {
  const RecipeModel({
    required this.id,
    required this.slug,
    required this.title,
    this.description,
    this.image,
    this.totalMinutes,
    this.servings,
    this.steps = const [],
    this.tags = const [],
    this.ingredients = const [],
  });

  final int id;
  final String slug;
  final String title;
  final String? description;
  final String? image;
  final int? totalMinutes;
  final int? servings;
  final List<String> steps;
  final List<String> tags;
  final List<RecipeIngredientModel> ingredients;

  factory RecipeModel.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final rawSteps = json['steps'];
    final rawIngredients = json['ingredients'];
    return RecipeModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      slug: (json['slug'] as String?) ?? '${json['id'] ?? ''}',
      title: (json['title'] ?? json['name'] ?? '') as String,
      description: json['description'] as String?,
      image: json['image'] as String?,
      totalMinutes:
          ((json['prep_minutes'] ?? json['total_minutes']) as num?)?.toInt(),
      servings: ((json['serves'] ?? json['servings']) as num?)?.toInt(),
      steps: rawSteps is List
          ? rawSteps.map((e) => e.toString()).toList()
          : const [],
      tags: rawTags is List
          ? rawTags.whereType<String>().toList()
          : const [],
      ingredients: rawIngredients is List
          ? rawIngredients
                .whereType<Map<String, dynamic>>()
                .map(RecipeIngredientModel.fromJson)
                .toList()
          : const [],
    );
  }
}
