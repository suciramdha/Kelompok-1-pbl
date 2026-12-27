/// Model master katalog dan outlet untuk layar owner.
///
/// Berbeda dari katalog pelanggan, model ini membawa data nonaktif/habis dan
/// seluruh tautan agar owner bisa mengelolanya tanpa deploy.
class OwnerCategory {
  const OwnerCategory({
    required this.id,
    required this.slug,
    required this.name,
    required this.sortOrder,
    required this.isActive,
  });

  final String id;
  final String slug;
  final String name;
  final int sortOrder;
  final bool isActive;
}

class OwnerMenu {
  const OwnerMenu({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.basePrice,
    required this.isAvailable,
    required this.isFeatured,
    required this.sortOrder,
    this.compareAtPrice,
    this.imageUrl,
    this.badge,
    this.cookTimeMinutes,
  });

  final String id;
  final String slug;
  final String name;
  final String description;
  final String categoryId;
  final int basePrice;
  final int? compareAtPrice;
  final String? imageUrl;
  final String? badge;
  final int? cookTimeMinutes;
  final bool isAvailable;
  final bool isFeatured;
  final int sortOrder;
}

class OwnerOptionGroup {
  const OwnerOptionGroup({
    required this.id,
    required this.slug,
    required this.name,
    required this.type,
    required this.isRequired,
    required this.minSelect,
    required this.sortOrder,
    this.maxSelect,
  });

  final String id;
  final String slug;
  final String name;

  /// `single` atau `multi`.
  final String type;
  final bool isRequired;
  final int minSelect;
  final int? maxSelect;
  final int sortOrder;

  bool get isSingle => type == 'single';
}

class OwnerOption {
  const OwnerOption({
    required this.id,
    required this.groupId,
    required this.slug,
    required this.name,
    required this.description,
    required this.priceDelta,
    required this.isRecommended,
    required this.maxQty,
    required this.sortOrder,
    required this.isActive,
    this.iconKey,
    this.tag,
  });

  final String id;
  final String groupId;
  final String slug;
  final String name;
  final String description;
  final int priceDelta;
  final String? iconKey;
  final bool isRecommended;
  final int maxQty;
  final int sortOrder;
  final bool isActive;
  final String? tag;
}

class OwnerMenuGroupLink {
  const OwnerMenuGroupLink({
    required this.menuId,
    required this.groupId,
    required this.sortOrder,
    this.isRequiredOverride,
    this.minSelectOverride,
    this.maxSelectOverride,
  });

  final String menuId;
  final String groupId;
  final int sortOrder;
  final bool? isRequiredOverride;
  final int? minSelectOverride;
  final int? maxSelectOverride;
}

class OwnerMenuOptionLink {
  const OwnerMenuOptionLink({
    required this.menuId,
    required this.optionId,
    required this.sortOrder,
    this.priceDeltaOverride,
    this.nameOverride,
    this.descriptionOverride,
  });

  final String menuId;
  final String optionId;
  final int sortOrder;
  final int? priceDeltaOverride;
  final String? nameOverride;
  final String? descriptionOverride;
}

class OwnerOutlet {
  const OwnerOutlet({
    required this.id,
    required this.name,
    required this.deliveryEnabled,
    required this.deliveryFeeFlat,
    required this.serviceFee,
    required this.isActive,
    this.addressLine,
    this.phone,
    this.latitude,
    this.longitude,
    this.freeDeliveryMin,
    this.maxDeliveryKm,
  });

  final String id;
  final String name;
  final String? addressLine;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final bool deliveryEnabled;
  final int deliveryFeeFlat;
  final int serviceFee;
  final int? freeDeliveryMin;
  final double? maxDeliveryKm;
  final bool isActive;
}

class OwnerSnapshot {
  const OwnerSnapshot({
    required this.categories,
    required this.menus,
    required this.groups,
    required this.options,
    required this.menuGroupLinks,
    required this.menuOptionLinks,
    this.outlet,
  });

  final List<OwnerCategory> categories;
  final List<OwnerMenu> menus;
  final List<OwnerOptionGroup> groups;
  final List<OwnerOption> options;
  final List<OwnerMenuGroupLink> menuGroupLinks;
  final List<OwnerMenuOptionLink> menuOptionLinks;
  final OwnerOutlet? outlet;

  OwnerCategory? categoryById(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  OwnerMenu? menuById(String id) {
    for (final menu in menus) {
      if (menu.id == id) return menu;
    }
    return null;
  }

  OwnerOptionGroup? groupById(String id) {
    for (final group in groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  int menuCountForCategory(String categoryId) =>
      menus.where((menu) => menu.categoryId == categoryId).length;

  int optionCountForGroup(String groupId) =>
      options.where((option) => option.groupId == groupId).length;

  int get soldOutMenuCount => menus.where((menu) => !menu.isAvailable).length;
}

class OwnerCategoryInput {
  const OwnerCategoryInput({
    this.id,
    required this.slug,
    required this.name,
    required this.sortOrder,
    required this.isActive,
  });

  final String? id;
  final String slug;
  final String name;
  final int sortOrder;
  final bool isActive;
}

class OwnerMenuInput {
  const OwnerMenuInput({
    this.id,
    required this.slug,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.basePrice,
    required this.isAvailable,
    required this.isFeatured,
    required this.sortOrder,
    this.compareAtPrice,
    this.imageUrl,
    this.badge,
    this.cookTimeMinutes,
  });

  final String? id;
  final String slug;
  final String name;
  final String description;
  final String categoryId;
  final int basePrice;
  final int? compareAtPrice;
  final String? imageUrl;
  final String? badge;
  final int? cookTimeMinutes;
  final bool isAvailable;
  final bool isFeatured;
  final int sortOrder;
}

class OwnerOptionGroupInput {
  const OwnerOptionGroupInput({
    this.id,
    required this.slug,
    required this.name,
    required this.type,
    required this.isRequired,
    required this.minSelect,
    required this.sortOrder,
    this.maxSelect,
  });

  final String? id;
  final String slug;
  final String name;
  final String type;
  final bool isRequired;
  final int minSelect;
  final int? maxSelect;
  final int sortOrder;
}

class OwnerOptionInput {
  const OwnerOptionInput({
    this.id,
    required this.groupId,
    required this.slug,
    required this.name,
    required this.description,
    required this.priceDelta,
    required this.isRecommended,
    required this.maxQty,
    required this.sortOrder,
    required this.isActive,
    this.iconKey,
    this.tag,
  });

  final String? id;
  final String groupId;
  final String slug;
  final String name;
  final String description;
  final int priceDelta;
  final String? iconKey;
  final bool isRecommended;
  final int maxQty;
  final int sortOrder;
  final bool isActive;
  final String? tag;
}

class OwnerOutletInput {
  const OwnerOutletInput({
    required this.id,
    required this.name,
    required this.deliveryEnabled,
    required this.deliveryFeeFlat,
    required this.serviceFee,
    this.addressLine,
    this.phone,
    this.latitude,
    this.longitude,
    this.freeDeliveryMin,
    this.maxDeliveryKm,
  });

  final String id;
  final String name;
  final String? addressLine;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final bool deliveryEnabled;
  final int deliveryFeeFlat;
  final int serviceFee;
  final int? freeDeliveryMin;
  final double? maxDeliveryKm;
}

final ownerSlugPattern = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');

bool isValidOwnerSlug(String value) => ownerSlugPattern.hasMatch(value.trim());

String slugifyOwnerName(String name) {
  final normalized = name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '')
      .replaceAll(RegExp(r'-{2,}'), '-');
  return normalized;
}
