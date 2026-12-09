import '../entities/catalog_category.dart';
import '../entities/catalog_menu_summary.dart';
import '../entities/menu_detail.dart';

/// Potongan katalog untuk Beranda: kategori aktif, menu per kategori, featured.
class CatalogSnapshot {
  const CatalogSnapshot({
    required this.categories,
    required this.menusByCategoryId,
    required this.menus,
    required this.featured,
  });

  final List<CatalogCategory> categories;
  final Map<String, List<CatalogMenuSummary>> menusByCategoryId;
  final List<CatalogMenuSummary> menus;
  final CatalogMenuSummary? featured;
}

abstract interface class CatalogRepository {
  /// Membaca katalog publik yang dibutuhkan Beranda dalam satu panggilan.
  Future<CatalogSnapshot> fetchSnapshot();

  /// Detail menu + grup opsi + opsi + override; `null` bila slug tidak ada.
  Future<MenuDetail?> fetchMenuBySlug(String slug);
}
