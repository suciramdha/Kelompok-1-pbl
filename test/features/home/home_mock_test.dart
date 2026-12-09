import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/home/presentation/models/dish_model.dart';

import '../../fixtures/catalog/home_fixture.dart';

void main() {
  test('mock Beranda memiliki konten yang lengkap', () {
    expect(HomeCategory.values, hasLength(5));
    expect(featuredDish.price, 10000);
    expect(foodDishes, hasLength(8));
    expect(snackDishes, hasLength(5));
    expect(drinkDishes, hasLength(5));
    expect(foodDishes.any((dish) => dish.spiceLevel != null), isTrue);
  });
}
