class CatalogMenu {
  const CatalogMenu({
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

  bool get isStockOut => trackStock && stockQuantity <= 0;
  bool get isEffectivelyAvailable => isAvailable && !isStockOut;
  String? get stockLabel {
    if (!trackStock) return null;
    if (stockQuantity <= 0) return 'Habis';
    return 'Sisa $stockQuantity';
  }
}
