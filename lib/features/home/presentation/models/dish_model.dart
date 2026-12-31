/// Kategori Beranda yang dinamis dari katalog owner.
///
/// Nilai `all` adalah filter sentinel. Kategori lain berasal dari tabel
/// kategori aktif, jadi kategori baru buatan owner langsung bisa tampil
/// tanpa perubahan kode.
class HomeCategory {
  const HomeCategory({
    required this.id,
    required this.slug,
    required this.label,
    this.sortOrder = 0,
  });

  static const all = HomeCategory(id: 'all', slug: 'all', label: 'Semua');
  static const seblak = HomeCategory(
    id: 'seblak',
    slug: 'seblak',
    label: 'Seblak',
  );
  static const food = HomeCategory(
    id: 'makanan',
    slug: 'makanan',
    label: 'Makanan',
  );
  static const snack = HomeCategory(
    id: 'cemilan',
    slug: 'cemilan',
    label: 'Cemilan',
  );
  static const drink = HomeCategory(
    id: 'minuman',
    slug: 'minuman',
    label: 'Minuman',
  );

  final String id;
  final String slug;
  final String label;
  final int sortOrder;

  bool get isAll => id == all.id;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is HomeCategory && other.id == id;

  @override
  int get hashCode => id.hashCode;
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
    this.stockLabel,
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
  final String? stockLabel;
}
