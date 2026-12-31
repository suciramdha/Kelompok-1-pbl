import 'package:flutter/material.dart';

import '../../../../core/ui/app_spice_selector.dart';
import '../../../catalog/domain/entities/menu_detail.dart';
import '../widgets/menu_hero.dart';

class ToppingOption {
  const ToppingOption({
    required this.id,
    required this.optionId,
    required this.name,
    required this.description,
    required this.price,
    this.stockLabel,
    this.isStockOut = false,
  });

  /// Slug opsi; dipakai untuk hidrasi item keranjang.
  final String id;

  /// UUID opsi di database.
  final String optionId;
  final String name;
  final String description;
  final int price;
  final String? stockLabel;
  final bool isStockOut;
}

class MenuDetailModel {
  const MenuDetailModel({
    required this.id,
    required this.menuUuid,
    required this.name,
    required this.description,
    required this.price,
    required this.imageSeed,
    this.originalPrice,
    this.heroBadges = const [],
    this.cookTime,
    this.spiceOptions = const [],
    this.spiceOptionIds = const {},
    this.toppings = const [],
    this.temperatureOptions = const [],
    this.temperatureOptionIds = const {},
    this.noteMaxLength = 120,
    this.isAvailable = true,
    this.isCustomizable = false,
    this.stockLabel,
    this.stockQuantity,
  });

  /// Memetakan detail katalog ke model layar Detail Menu.
  factory MenuDetailModel.fromCatalog(MenuDetail detail) {
    final menu = detail.menu;
    return MenuDetailModel(
      id: menu.slug,
      menuUuid: menu.id,
      name: menu.name,
      description: menu.description,
      price: menu.basePrice,
      // Data lama bisa punya harga coret sama/lebih kecil dari harga
      // jual; itu bukan diskon dan tidak boleh tampil dicoret.
      originalPrice:
          menu.compareAtPrice != null && menu.compareAtPrice! > menu.basePrice
          ? menu.compareAtPrice
          : null,
      imageSeed: menu.imageUrl ?? menu.slug,
      heroBadges: [
        if (menu.badge != null)
          MenuHeroBadge(
            label: menu.badge!,
            icon: Icons.local_fire_department_rounded,
            emphasized: true,
          ),
      ],
      cookTime: formatCookTime(menu.cookTimeMinutes),
      spiceOptions: [
        for (final option in detail.spiceOptions)
          if (option.spiceLevel != null)
            AppSpiceOption(
              level: option.spiceLevel!,
              title: option.displayName,
              tag: option.tag ?? '',
              description: option.displayDescription,
              tagIcon: spiceTagIcon(option.tag),
            ),
      ],
      spiceOptionIds: {
        for (final option in detail.spiceOptions)
          if (option.spiceLevel != null) option.spiceLevel!: option.id,
      },
      toppings: [
        for (final option in detail.additionToppings)
          ToppingOption(
            id: option.slug,
            optionId: option.id,
            name: option.displayName,
            description: option.displayDescription,
            price: option.effectivePrice,
            stockLabel: option.stockLabel,
            isStockOut: option.isStockOut,
          ),
      ],
      temperatureOptions: [
        for (final option in detail.temperatureOptions) option.name,
      ],
      temperatureOptionIds: {
        for (final option in detail.temperatureOptions) option.name: option.id,
      },
      isAvailable: menu.isEffectivelyAvailable,
      stockLabel: menu.stockLabel,
      stockQuantity: menu.trackStock ? menu.stockQuantity : null,
      isCustomizable: detail.isCustomizable,
    );
  }

  final String id;

  /// UUID menu di database; dipakai repository keranjang.
  final String menuUuid;
  final String name;
  final String description;
  final int price;
  final int? originalPrice;
  final String imageSeed;
  final List<MenuHeroBadge> heroBadges;
  final String? cookTime;
  final List<AppSpiceOption> spiceOptions;

  /// Level pedas → UUID opsi.
  final Map<int, String> spiceOptionIds;
  final List<ToppingOption> toppings;
  final List<String> temperatureOptions;

  /// Nama suhu → UUID opsi.
  final Map<String, String> temperatureOptionIds;
  final int noteMaxLength;
  final bool isAvailable;
  final bool isCustomizable;
  final String? stockLabel;
  final int? stockQuantity;
}

/// Waktu masak dibulatkan ke rentang 5 menit agar copy desain tetap sama.
String? formatCookTime(int? minutes) {
  if (minutes == null) return null;
  final lower = (minutes ~/ 5) * 5;
  return '$lower-${lower + 5} Menit Masak';
}

IconData? spiceTagIcon(String? tag) => switch (tag) {
  'Favorit' => Icons.thumb_up_rounded,
  'Ekstrem' => Icons.whatshot_rounded,
  _ => null,
};
