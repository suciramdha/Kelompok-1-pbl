import '../../../catalog/domain/entities/catalog_menu_summary.dart';
import '../../../catalog/domain/repositories/catalog_repository.dart';
import '../models/dish_model.dart';

/// Data Beranda yang sudah dipetakan ke model UI.
class HomeCatalog {
  const HomeCatalog({
    required this.categories,
    required this.dishesByCategory,
    this.featured,
  });

  factory HomeCatalog.fromSnapshot(CatalogSnapshot snapshot) {
    final categoryBySlug = <String, HomeCategory>{};
    final categories = <HomeCategory>[HomeCategory.all];
    for (final category in snapshot.categories) {
      final mapped = _categoryFor(category.slug);
      if (mapped == null || categories.contains(mapped)) continue;
      categories.add(mapped);
      categoryBySlug[category.id] = mapped;
    }

    final dishesByCategory = <HomeCategory, List<DishModel>>{};
    for (final entry in snapshot.menusByCategoryId.entries) {
      final mapped = categoryBySlug[entry.key];
      if (mapped == null) continue;
      final dishes = <DishModel>[];
      for (final summary in entry.value) {
        final dish = _dish(summary, mapped);
        if (dish != null) dishes.add(dish);
      }
      if (dishes.isNotEmpty) dishesByCategory[mapped] = dishes;
    }

    DishModel? featured;
    final featuredSummary = snapshot.featured;
    if (featuredSummary != null) {
      final mapped = categoryBySlug[featuredSummary.menu.categoryId];
      if (mapped != null) featured = _dish(featuredSummary, mapped);
    }

    return HomeCatalog(
      categories: categories,
      dishesByCategory: dishesByCategory,
      featured: featured,
    );
  }

  final List<HomeCategory> categories;
  final Map<HomeCategory, List<DishModel>> dishesByCategory;
  final DishModel? featured;

  bool get isEmpty => dishesByCategory.isEmpty && featured == null;

  static HomeCategory? _categoryFor(String slug) => switch (slug) {
    'seblak' => HomeCategory.seblak,
    'makanan' => HomeCategory.food,
    'cemilan' => HomeCategory.snack,
    'minuman' => HomeCategory.drink,
    _ => null,
  };

  static DishModel? _dish(CatalogMenuSummary summary, HomeCategory category) {
    final menu = summary.menu;
    return DishModel(
      id: menu.slug,
      name: menu.name,
      description: menu.description,
      price: menu.basePrice,
      category: category,
      imageSeed: menu.imageUrl ?? menu.slug,
      spiceLevel: summary.maxSpiceLevel,
      spiceLabel: spiceLabelFor(summary.spiceLevels),
      badge: menu.badge,
      isAvailable: menu.isAvailable,
      isCustomizable: summary.isCustomizable,
    );
  }
}

/// Label pedas dari rentang opsi yang benar-benar ditawarkan menu.
String? spiceLabelFor(List<int> levels) {
  if (levels.isEmpty) return null;
  final min = levels.first;
  final max = levels.last;
  return min == max ? 'Lvl $min' : 'Lvl $min–$max';
}
