import 'package:flutter/material.dart';

import '../../../catalog/domain/entities/menu_detail.dart';
import 'menu_detail_model.dart';

const kSeblakPrasmananId = 'seblak-prasmanan-komplit';

class CustomizeKuahOption {
  const CustomizeKuahOption({
    required this.id,
    required this.optionId,
    required this.name,
    required this.description,
    this.tag,
  });

  /// Slug opsi.
  final String id;

  /// UUID opsi.
  final String optionId;
  final String name;
  final String description;
  final String? tag;
}

class CustomizeSpiceLevel {
  const CustomizeSpiceLevel({
    required this.level,
    required this.optionId,
    required this.name,
    required this.description,
    required this.icon,
    this.recommended = false,
  });

  final int level;
  final String optionId;
  final String name;
  final String description;
  final IconData icon;
  final bool recommended;
}

class CustomizeTopping {
  const CustomizeTopping({
    required this.id,
    required this.optionId,
    required this.name,
    required this.description,
    required this.price,
    required this.imageSeed,
    this.maxQty = 20,
    this.stockLabel,
    this.isStockOut = false,
  });

  /// Slug opsi.
  final String id;

  /// UUID opsi.
  final String optionId;
  final String name;
  final String description;
  final int price;
  final String imageSeed;
  final int maxQty;
  final String? stockLabel;
  final bool isStockOut;
}

class CustomizeToppingGroup {
  const CustomizeToppingGroup({
    required this.icon,
    required this.label,
    required this.toppings,
  });

  final IconData icon;
  final String label;
  final List<CustomizeTopping> toppings;
}

class CustomizeModel {
  const CustomizeModel({
    required this.id,
    required this.menuUuid,
    required this.name,
    required this.description,
    required this.cookTime,
    required this.imageSeed,
    required this.kuahOptions,
    required this.spiceLevels,
    required this.toppingGroups,
    this.isAvailable = true,
  });

  /// `null` bila menu tidak punya grup kuah dan topping prasmanan.
  static CustomizeModel? fromCatalog(MenuDetail detail) {
    if (!detail.isCustomizable) return null;
    final menu = detail.menu;

    final kuahGroup = _group(detail, 'kuah');
    final spiceGroup = _group(detail, 'level-pedas');
    final groups = <CustomizeToppingGroup>[];
    for (final group in detail.groups) {
      if (group.slug == 'topping-tambahan') continue;
      if (!group.slug.startsWith('topping-') || group.options.isEmpty) continue;
      groups.add(
        CustomizeToppingGroup(
          icon: _toppingGroupIcon(group.slug),
          label: group.name.toUpperCase(),
          toppings: [
            for (final option in group.options)
              CustomizeTopping(
                id: option.slug,
                optionId: option.id,
                name: option.displayName,
                description: option.displayDescription,
                price: option.effectivePrice,
                imageSeed: option.slug,
                maxQty: option.trackStock
                    ? (option.maxQty < option.stockQuantity
                          ? option.maxQty
                          : option.stockQuantity)
                    : option.maxQty,
                stockLabel: option.stockLabel,
                isStockOut: option.isStockOut,
              ),
          ],
        ),
      );
    }

    return CustomizeModel(
      id: menu.slug,
      menuUuid: menu.id,
      name: menu.name,
      description: menu.description,
      cookTime: formatCookTime(menu.cookTimeMinutes) ?? '',
      imageSeed: menu.imageUrl ?? menu.slug,
      kuahOptions: [
        for (final option in kuahGroup?.options ?? const [])
          CustomizeKuahOption(
            id: option.slug,
            optionId: option.id,
            name: option.displayName,
            description: option.displayDescription,
            tag: option.tag,
          ),
      ],
      spiceLevels: [
        for (final option in spiceGroup?.options ?? const [])
          if (option.spiceLevel != null)
            CustomizeSpiceLevel(
              level: option.spiceLevel!,
              optionId: option.id,
              name: option.name,
              description: option.description,
              icon: _spiceIcon(option.iconKey),
              recommended: option.isRecommended,
            ),
      ],
      toppingGroups: groups,
      isAvailable: menu.isEffectivelyAvailable,
    );
  }

  /// Produk kosong agar provider tetap sinkron sebelum detail selesai dimuat.
  factory CustomizeModel.empty(String id) => CustomizeModel(
    id: id,
    menuUuid: id,
    name: '',
    description: '',
    cookTime: '',
    imageSeed: id,
    kuahOptions: const [],
    spiceLevels: const [],
    toppingGroups: const [],
  );

  final String id;

  /// UUID menu di database; dipakai repository keranjang.
  final String menuUuid;
  final String name;
  final String description;
  final String cookTime;
  final String imageSeed;
  final List<CustomizeKuahOption> kuahOptions;
  final List<CustomizeSpiceLevel> spiceLevels;
  final List<CustomizeToppingGroup> toppingGroups;
  final bool isAvailable;

  static CatalogOptionGroup? _group(MenuDetail detail, String slug) {
    for (final group in detail.groups) {
      if (group.slug == slug) return group;
    }
    return null;
  }

  static IconData _spiceIcon(String? iconKey) => switch (iconKey) {
    'sentiment_satisfied' => Icons.sentiment_satisfied_alt_rounded,
    'whatshot' => Icons.whatshot_rounded,
    'dangerous' => Icons.dangerous_rounded,
    _ => Icons.local_fire_department_rounded,
  };

  static IconData _toppingGroupIcon(String slug) => switch (slug) {
    'topping-kerupuk-karbo' => Icons.bakery_dining_outlined,
    'topping-frozen' => Icons.set_meal_outlined,
    'topping-protein' => Icons.egg_outlined,
    _ => Icons.add_circle_outline_rounded,
  };
}
