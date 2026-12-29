import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/catalog/domain/entities/catalog_menu.dart';
import 'package:lokuak/features/catalog/domain/entities/menu_detail.dart';
import 'package:lokuak/features/menu/presentation/models/menu_detail_model.dart';

MenuDetailModel _model({required int basePrice, int? compareAtPrice}) {
  return MenuDetailModel.fromCatalog(
    MenuDetail(
      menu: CatalogMenu(
        id: 'menu-1',
        slug: 'teh-es',
        name: 'Teh Es',
        description: '',
        categoryId: 'minuman',
        basePrice: basePrice,
        compareAtPrice: compareAtPrice,
        isAvailable: true,
        isFeatured: false,
        sortOrder: 0,
      ),
      groups: const [],
    ),
  );
}

void main() {
  test('harga coret hanya tampil bila lebih besar dari harga jual', () {
    expect(_model(basePrice: 5000, compareAtPrice: 5000).originalPrice, isNull);
    expect(_model(basePrice: 5000, compareAtPrice: 4000).originalPrice, isNull);
    expect(_model(basePrice: 5000, compareAtPrice: 7000).originalPrice, 7000);
    expect(_model(basePrice: 5000).originalPrice, isNull);
  });
}
