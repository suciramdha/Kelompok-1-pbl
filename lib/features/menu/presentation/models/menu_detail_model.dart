import 'package:flutter/material.dart';

import '../../../../core/ui/app_spice_selector.dart';
import '../../../catalog/domain/entities/menu_detail.dart';
import '../widgets/menu_hero.dart';

class ToppingOption {
  const ToppingOption({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
  });

  final String id;
  final String name;
  final String description;
  final int price;
}

class MenuDetailModel {
  const MenuDetailModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageSeed,
    this.originalPrice,
    this.heroBadges = const [],
    this.cookTime,
    this.spiceOptions = const [],
    this.toppings = const [],
    this.temperatureOptions = const [],
    this.noteMaxLength = 120,
    this.isAvailable = true,
    this.isCustomizable = false,
  });

  /// Memetakan detail katalog ke model layar Detail Menu.
  factory MenuDetailModel.fromCatalog(MenuDetail detail) {
    final menu = detail.menu;
    return MenuDetailModel(
      id: menu.slug,
      name: menu.name,
      description: menu.description,
      price: menu.basePrice,
      originalPrice: menu.compareAtPrice,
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
      toppings: [
        for (final option in detail.additionToppings)
          ToppingOption(
            id: option.slug,
            name: option.displayName,
            description: option.displayDescription,
            price: option.effectivePrice,
          ),
      ],
      temperatureOptions: [
        for (final option in detail.temperatureOptions) option.name,
      ],
      isAvailable: menu.isAvailable,
      isCustomizable: detail.isCustomizable,
    );
  }

  final String id;
  final String name;
  final String description;
  final int price;
  final int? originalPrice;
  final String imageSeed;
  final List<MenuHeroBadge> heroBadges;
  final String? cookTime;
  final List<AppSpiceOption> spiceOptions;
  final List<ToppingOption> toppings;
  final List<String> temperatureOptions;
  final int noteMaxLength;
  final bool isAvailable;
  final bool isCustomizable;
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
