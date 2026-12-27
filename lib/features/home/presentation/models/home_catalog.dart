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
    final sortedCategories = [...snapshot.categories]
      ..sort((a, b) {
        final bySort = a.sortOrder.compareTo(b.sortOrder);
        return bySort != 0 ? bySort : a.name.compareTo(b.name);
      });
    final categoryById = <String, HomeCategory>{
      for (final category in sortedCategories)
        category.id: HomeCategory(
          id: category.id,
          slug: category.slug,
          label: category.name,
          sortOrder: category.sortOrder,
        ),
    };

    final dishesByCategory = <HomeCategory, List<DishModel>>{};
    for (final category in sortedCategories) {
      final info = categoryById[category.id]!;
      final summaries = snapshot.menusByCategoryId[category.id] ?? const [];
      final dishes = [for (final summary in summaries) _dish(summary, info)];
      if (dishes.isNotEmpty) dishesByCategory[info] = dishes;
    }

    DishModel? featured;
    final featuredSummary = snapshot.featured;
    if (featuredSummary != null) {
      final info = categoryById[featuredSummary.menu.categoryId];
      if (info != null) featured = _dish(featuredSummary, info);
    }

    return HomeCatalog(
      categories: [
        HomeCategory.all,
        for (final category in sortedCategories)
          if (dishesByCategory.containsKey(categoryById[category.id]))
            categoryById[category.id]!,
      ],
      dishesByCategory: dishesByCategory,
      featured: featured,
    );
  }

  final List<HomeCategory> categories;
  final Map<HomeCategory, List<DishModel>> dishesByCategory;
  final DishModel? featured;

  bool get isEmpty => dishesByCategory.isEmpty && featured == null;

  static DishModel _dish(CatalogMenuSummary summary, HomeCategory category) {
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
