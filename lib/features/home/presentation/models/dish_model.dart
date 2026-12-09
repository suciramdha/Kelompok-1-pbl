enum HomeCategory { all, seblak, food, snack, drink }

extension HomeCategoryX on HomeCategory {
  String get label => switch (this) {
    HomeCategory.all => 'Semua',
    HomeCategory.seblak => 'Seblak',
    HomeCategory.food => 'Makanan',
    HomeCategory.snack => 'Cemilan',
    HomeCategory.drink => 'Minuman',
  };
}

class DishModel {
  const DishModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.imageSeed,
    this.spiceLevel,
    this.spiceLabel,
    this.badge,
    this.isAvailable = true,
    this.isCustomizable = false,
  });

  final String id;
  final String name;
  final String description;
  final int price;
  final HomeCategory category;
  final String imageSeed;
  final int? spiceLevel;
  final String? spiceLabel;
  final String? badge;
  final bool isAvailable;
  final bool isCustomizable;
}
