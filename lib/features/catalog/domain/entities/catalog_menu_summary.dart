import 'catalog_menu.dart';

/// Ringkasan menu untuk Beranda: data tabel + turunan dari opsi yang ditawarkan.
class CatalogMenuSummary {
  const CatalogMenuSummary({
    required this.menu,
    required this.spiceLevels,
    required this.isCustomizable,
  });

  final CatalogMenu menu;
  final List<int> spiceLevels;
  final bool isCustomizable;

  int? get maxSpiceLevel =>
      spiceLevels.isEmpty ? null : spiceLevels.reduce((a, b) => a > b ? a : b);
}
