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

  /// Menu satu kategori yang lolos filter pencarian Beranda.
  ///
  /// Kategori dipilih lewat chip, kata kunci dicocokkan ke nama dan
  /// deskripsi menu. Keduanya berjalan bersamaan.
  List<DishModel> dishesFor(
    HomeCategory category, {
    String query = '',
    String? excludeDishId,
  }) {
    return (dishesByCategory[category] ?? const <DishModel>[])
        .where((dish) => dish.id != excludeDishId)
        .where((dish) => dishMatchesSearchQuery(dish, query))
        .toList();
  }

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
      isAvailable: menu.isEffectivelyAvailable,
      stockLabel: menu.stockLabel,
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

/// Kata kunci kosong cocok dengan semua menu. Selain itu nama dan
/// deskripsi dicocokkan tanpa membedakan huruf besar/kecil.
bool dishMatchesSearchQuery(DishModel dish, String query) {
  final keyword = query.trim().toLowerCase();
  if (keyword.isEmpty) return true;
  return dish.name.toLowerCase().contains(keyword) ||
      dish.description.toLowerCase().contains(keyword);
}
