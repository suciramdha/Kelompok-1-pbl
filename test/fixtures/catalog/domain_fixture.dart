import 'package:lokuak/features/catalog/domain/entities/catalog_menu.dart';
import 'package:lokuak/features/catalog/domain/entities/menu_detail.dart';

/// Detail domain minimal untuk meng-override provider di widget test.
MenuDetail dummyMenuDetail(String slug) {
  return MenuDetail(
    menu: CatalogMenu(
      id: 'menu-$slug',
      slug: slug,
      name: slug,
      description: '',
      categoryId: 'category',
      basePrice: 0,
      isAvailable: true,
      isFeatured: false,
      sortOrder: 0,
    ),
    groups: const [],
  );
}
