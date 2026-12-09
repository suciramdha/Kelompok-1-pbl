class CatalogCategory {
  const CatalogCategory({
    required this.id,
    required this.slug,
    required this.name,
    required this.sortOrder,
  });

  final String id;
  final String slug;
  final String name;
  final int sortOrder;
}
