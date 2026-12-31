import '../../domain/entities/catalog_category.dart';
import '../../domain/entities/catalog_menu.dart';
import '../../domain/entities/catalog_option.dart';
import '../../domain/entities/menu_detail.dart';

Map<String, dynamic> _asMap(dynamic value) =>
    Map<String, dynamic>.from(value as Map);

List<Map<String, dynamic>> _asMapList(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((row) => Map<String, dynamic>.from(row))
      .toList(growable: false);
}

int _asInt(dynamic value) => (value as num).toInt();

int? _asIntOrNull(dynamic value) =>
    value == null ? null : (value as num).toInt();

String? _asStringOrNull(dynamic value) => value as String?;

class CategoryDto {
  const CategoryDto({
    required this.id,
    required this.slug,
    required this.name,
    required this.sortOrder,
  });

  factory CategoryDto.fromRow(Map<String, dynamic> row) {
    return CategoryDto(
      id: row['id'] as String,
      slug: row['slug'] as String,
      name: row['name'] as String,
      sortOrder: _asInt(row['sort_order']),
    );
  }

  final String id;
  final String slug;
  final String name;
  final int sortOrder;

  CatalogCategory toEntity() =>
      CatalogCategory(id: id, slug: slug, name: name, sortOrder: sortOrder);

  Map<String, dynamic> toMap() => {
    'id': id,
    'slug': slug,
    'name': name,
    'sort_order': sortOrder,
  };
}

class MenuDto {
  const MenuDto({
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
    this.trackStock = false,
    this.stockQuantity = 0,
    this.stockLowThreshold = 5,
  });

  factory MenuDto.fromRow(Map<String, dynamic> row) {
    return MenuDto(
      id: row['id'] as String,
      slug: row['slug'] as String,
      name: row['name'] as String,
      description: (row['description'] as String?) ?? '',
      categoryId: row['category_id'] as String,
      basePrice: _asInt(row['base_price']),
      compareAtPrice: _asIntOrNull(row['compare_at_price']),
      imageUrl: _asStringOrNull(row['image_url']),
      badge: _asStringOrNull(row['badge']),
      cookTimeMinutes: _asIntOrNull(row['cook_time_minutes']),
      isAvailable: row['is_available'] as bool,
      isFeatured: row['is_featured'] as bool,
      sortOrder: _asInt(row['sort_order']),
      trackStock: row['track_stock'] as bool? ?? false,
      stockQuantity: _asIntOrNull(row['stock_quantity']) ?? 0,
      stockLowThreshold: _asIntOrNull(row['stock_low_threshold']) ?? 5,
    );
  }

  final String id;
  final String slug;
  final String name;
  final String description;
  final String categoryId;
  final int basePrice;
  final bool isAvailable;
  final bool isFeatured;
  final int sortOrder;
  final int? compareAtPrice;
  final String? imageUrl;
  final String? badge;
  final int? cookTimeMinutes;
  final bool trackStock;
  final int stockQuantity;
  final int stockLowThreshold;

  CatalogMenu toEntity() => CatalogMenu(
    id: id,
    slug: slug,
    name: name,
    description: description,
    categoryId: categoryId,
    basePrice: basePrice,
    compareAtPrice: compareAtPrice,
    imageUrl: imageUrl,
    badge: badge,
    cookTimeMinutes: cookTimeMinutes,
    isAvailable: isAvailable,
    isFeatured: isFeatured,
    sortOrder: sortOrder,
    trackStock: trackStock,
    stockQuantity: stockQuantity,
    stockLowThreshold: stockLowThreshold,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'slug': slug,
    'name': name,
    'description': description,
    'category_id': categoryId,
    'base_price': basePrice,
    'compare_at_price': compareAtPrice,
    'image_url': imageUrl,
    'badge': badge,
    'cook_time_minutes': cookTimeMinutes,
    'is_available': isAvailable,
    'is_featured': isFeatured,
    'sort_order': sortOrder,
    'track_stock': trackStock,
    'stock_quantity': stockQuantity,
    'stock_low_threshold': stockLowThreshold,
  };
}

/// Tautan menu ↔ opsi untuk Beranda: cukup untuk rentang pedas dan jenis menu.
class MenuOptionLinkDto {
  const MenuOptionLinkDto({
    required this.menuId,
    required this.optionSlug,
    required this.groupSlug,
    required this.isActive,
  });

  factory MenuOptionLinkDto.fromRow(Map<String, dynamic> row) {
    final option = _asMap(row['options']);
    final group = _asMap(option['option_groups']);
    return MenuOptionLinkDto(
      menuId: row['menu_id'] as String,
      optionSlug: option['slug'] as String,
      groupSlug: group['slug'] as String,
      isActive: option['is_active'] as bool,
    );
  }

  final String menuId;
  final String optionSlug;
  final String groupSlug;
  final bool isActive;

  Map<String, dynamic> toMap() => {
    'menu_id': menuId,
    'option_slug': optionSlug,
    'group_slug': groupSlug,
    'is_active': isActive,
  };
}

class MenuOptionDto {
  const MenuOptionDto({
    required this.id,
    required this.groupId,
    required this.groupSlug,
    required this.groupName,
    required this.groupType,
    required this.groupSortOrder,
    required this.slug,
    required this.name,
    required this.description,
    required this.priceDelta,
    required this.isRecommended,
    required this.maxQty,
    required this.sortOrder,
    required this.isActive,
    this.tag,
    this.iconKey,
    this.nameOverride,
    this.descriptionOverride,
    this.priceDeltaOverride,
    this.stockItemId,
    this.stockName,
    this.trackStock = false,
    this.stockQuantity = 0,
    this.stockLowThreshold = 5,
  });

  /// [row] adalah baris `menu_options`; nama/deskripsi override melekat di sana.
  factory MenuOptionDto.fromRow(Map<String, dynamic> row) {
    final option = _asMap(row['options']);
    final group = _asMap(option['option_groups']);
    final stock = option['stock_items'] is Map
        ? _asMap(option['stock_items'])
        : null;
    return MenuOptionDto(
      id: option['id'] as String,
      groupId: option['group_id'] as String,
      groupSlug: group['slug'] as String,
      groupName: group['name'] as String,
      groupType: group['type'] as String,
      groupSortOrder: _asInt(group['sort_order']),
      slug: option['slug'] as String,
      name: option['name'] as String,
      description: (option['description'] as String?) ?? '',
      priceDelta: _asInt(option['price_delta']),
      isRecommended: option['is_recommended'] as bool,
      maxQty: _asInt(option['max_qty']),
      sortOrder: _asInt(row['sort_order']),
      isActive: option['is_active'] as bool,
      tag: _asStringOrNull(option['tag']),
      iconKey: _asStringOrNull(option['icon_key']),
      nameOverride: _asStringOrNull(row['name_override']),
      descriptionOverride: _asStringOrNull(row['description_override']),
      priceDeltaOverride: _asIntOrNull(row['price_delta_override']),
      stockItemId: _asStringOrNull(option['stock_item_id']),
      stockName: stock == null ? null : _asStringOrNull(stock['name']),
      trackStock: stock?['track_stock'] as bool? ?? false,
      stockQuantity: _asIntOrNull(stock?['quantity']) ?? 0,
      stockLowThreshold: _asIntOrNull(stock?['low_threshold']) ?? 5,
    );
  }

  final String id;
  final String groupId;
  final String groupSlug;
  final String groupName;
  final String groupType;
  final int groupSortOrder;
  final String slug;
  final String name;
  final String description;
  final int priceDelta;
  final bool isRecommended;
  final int maxQty;
  final int sortOrder;
  final bool isActive;
  final String? tag;
  final String? iconKey;
  final String? nameOverride;
  final String? descriptionOverride;
  final int? priceDeltaOverride;
  final String? stockItemId;
  final String? stockName;
  final bool trackStock;
  final int stockQuantity;
  final int stockLowThreshold;

  CatalogOption toEntity() => CatalogOption(
    id: id,
    groupId: groupId,
    groupSlug: groupSlug,
    groupName: groupName,
    groupType: groupType,
    groupSortOrder: groupSortOrder,
    slug: slug,
    name: name,
    description: description,
    priceDelta: priceDelta,
    isRecommended: isRecommended,
    maxQty: maxQty,
    sortOrder: sortOrder,
    isActive: isActive,
    tag: tag,
    iconKey: iconKey,
    nameOverride: nameOverride,
    descriptionOverride: descriptionOverride,
    priceDeltaOverride: priceDeltaOverride,
    stockItemId: stockItemId,
    stockName: stockName,
    trackStock: trackStock,
    stockQuantity: stockQuantity,
    stockLowThreshold: stockLowThreshold,
  );

  Map<String, dynamic> toMap() => {
    'option_id': id,
    'sort_order': sortOrder,
    'price_delta_override': priceDeltaOverride,
    'name_override': nameOverride,
    'description_override': descriptionOverride,
  };
}

class MenuDetailDto {
  const MenuDetailDto({required this.menu, required this.options});

  factory MenuDetailDto.fromRow(Map<String, dynamic> row) {
    return MenuDetailDto(
      menu: MenuDto.fromRow(row),
      options: _asMapList(row['menu_options'])
          .map(MenuOptionDto.fromRow)
          .toList(growable: false),
    );
  }

  final MenuDto menu;
  final List<MenuOptionDto> options;

  MenuDetail toEntity() {
    final active = options.where((option) => option.isActive).toList()
      ..sort(_compareOptions);

    final grouped = <String, List<CatalogOption>>{};
    final groupsBySlug = <String, MenuOptionDto>{};
    for (final option in active) {
      groupsBySlug.putIfAbsent(option.groupSlug, () => option);
      grouped.putIfAbsent(option.groupSlug, () => []).add(option.toEntity());
    }

    final groups = groupsBySlug.values.toList()
      ..sort((a, b) => a.groupSortOrder.compareTo(b.groupSortOrder));

    return MenuDetail(
      menu: menu.toEntity(),
      groups: [
        for (final group in groups)
          CatalogOptionGroup(
            slug: group.groupSlug,
            name: group.groupName,
            type: group.groupType,
            sortOrder: group.groupSortOrder,
            options: grouped[group.groupSlug]!,
          ),
      ],
    );
  }

  static int _compareOptions(MenuOptionDto a, MenuOptionDto b) {
    final byGroup = a.groupSortOrder.compareTo(b.groupSortOrder);
    if (byGroup != 0) return byGroup;
    return a.sortOrder.compareTo(b.sortOrder);
  }

  Map<String, dynamic> toMap() => {
    'menu': menu.toMap(),
    'menu_options': options.map((option) => option.toMap()).toList(),
  };
}
