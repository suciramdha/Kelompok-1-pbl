import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/home/presentation/models/dish_model.dart';
import 'package:lokuak/features/home/presentation/models/home_catalog.dart';
import 'package:lokuak/features/home/presentation/widgets/home_search_field.dart';

DishModel _dish(String name, String description, HomeCategory category) {
  return DishModel(
    id: name.toLowerCase().replaceAll(' ', '-'),
    name: name,
    description: description,
    price: 10000,
    category: category,
    imageSeed: name,
  );
}

void main() {
  final tehEs = _dish('Teh Es', 'Segar dan manis', HomeCategory.drink);
  final mie = _dish('Mie Rawit Hijau', 'Pedas gurih', HomeCategory.food);
  final seblak = _dish('Seblak Original', 'Kuah kencur', HomeCategory.seblak);
  final catalog = HomeCatalog(
    categories: const [
      HomeCategory.all,
      HomeCategory.seblak,
      HomeCategory.food,
      HomeCategory.drink,
    ],
    dishesByCategory: {
      HomeCategory.seblak: [seblak],
      HomeCategory.food: [mie],
      HomeCategory.drink: [tehEs],
    },
  );

  group('pencarian Beranda', () {
    test('cocok nama dan deskripsi tanpa peduli huruf besar', () {
      expect(dishMatchesSearchQuery(tehEs, 'TEH'), isTrue);
      expect(dishMatchesSearchQuery(mie, 'gurih'), isTrue);
      expect(dishMatchesSearchQuery(mie, 'teh'), isFalse);
      expect(dishMatchesSearchQuery(mie, '  '), isTrue);
    });

    test('kategori dan pencarian berjalan bersamaan', () {
      expect(catalog.dishesFor(HomeCategory.drink, query: 'teh'), [tehEs]);
      expect(catalog.dishesFor(HomeCategory.food, query: 'teh'), isEmpty);
      expect(catalog.dishesFor(HomeCategory.food, query: 'mie'), [mie]);
    });

    test('kata kunci tidak ketemu menghasilkan daftar kosong', () {
      expect(catalog.dishesFor(HomeCategory.seblak, query: 'pizza'), isEmpty);
    });
  });

  testWidgets('kolom pencarian tanpa badge, X menghapus kata kunci', (
    tester,
  ) async {
    final controller = TextEditingController();
    var query = '';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: HomeSearchField(
              controller: controller,
              onChanged: (value) => query = value,
              onClear: () {
                controller.clear();
                query = '';
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Cari seblak, mie, minuman…'), findsOneWidget);
    expect(find.text('BARU'), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsNothing);

    await tester.enterText(find.byType(TextField), 'teh');
    await tester.pump();
    expect(query, 'teh');
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(query, isEmpty);
    expect(controller.text, isEmpty);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });
}
