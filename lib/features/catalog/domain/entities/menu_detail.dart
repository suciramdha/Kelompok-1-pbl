import 'catalog_menu.dart';
import 'catalog_option.dart';

class CatalogOptionGroup {
  const CatalogOptionGroup({
    required this.slug,
    required this.name,
    required this.type,
    required this.sortOrder,
    required this.options,
  });

  final String slug;
  final String name;
  final String type;
  final int sortOrder;
  final List<CatalogOption> options;
}

/// Menu lengkap dengan grup opsi yang ditautkan ke menu tersebut.
class MenuDetail {
  const MenuDetail({required this.menu, required this.groups});

  final CatalogMenu menu;
  final List<CatalogOptionGroup> groups;

  List<CatalogOption> get spiceOptions => _optionsIn('level-pedas');

  List<CatalogOption> get temperatureOptions => _optionsIn('suhu');

  List<CatalogOption> get additionToppings => _optionsIn('topping-tambahan');

  bool get isCustomizable =>
      _optionsIn('kuah').isNotEmpty &&
      groups.any(
        (group) =>
            group.slug.startsWith('topping-') && group.options.isNotEmpty,
      );

  List<CatalogOption> _optionsIn(String groupSlug) {
    for (final group in groups) {
      if (group.slug == groupSlug) return group.options;
    }
    return const [];
  }
}
