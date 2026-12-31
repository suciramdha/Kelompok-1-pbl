import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokuak/app/router/app_routes.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/catalog/data/models/catalog_dto.dart';
import 'package:lokuak/features/kasir/presentation/models/kasir_dashboard_data.dart';
import 'package:lokuak/features/kasir/presentation/providers/kasir_providers.dart';
import 'package:lokuak/features/owner/domain/entities/owner_models.dart';
import 'package:lokuak/features/owner/presentation/pages/owner_stock_page.dart';
import 'package:lokuak/features/owner/presentation/providers/owner_providers.dart';

import '../../helpers/fake_owner_repository.dart';

Future<void> _pumpStock(
  WidgetTester tester,
  FakeOwnerRepository repository,
) async {
  tester.view.physicalSize = const Size(390, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final orders = fakeOwnerOrders();
  final router = GoRouter(
    initialLocation: AppRoutes.ownerStock,
    routes: [
      GoRoute(
        path: AppRoutes.ownerStock,
        builder: (context, state) => const OwnerStockPage(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ownerRepositoryProvider.overrideWithValue(repository),
        ownerOrdersProvider.overrideWith((ref) => Stream.value(orders)),
        kasirDashboardProvider.overrideWith(
          (ref) => Stream.value(KasirDashboardData.fromOrders(orders)),
        ),
        sessionProvider.overrideWithValue(
          const AuthSession(
            id: 'owner-1',
            email: 'owner@lokuak.dev',
            role: UserRole.owner,
          ),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('DTO katalog membaca stok menu dan topping bersama', () {
    final menu = MenuDto.fromRow({
      'id': 'menu-1',
      'slug': 'ayam-penyet',
      'name': 'Ayam Penyet',
      'description': '',
      'category_id': 'cat-1',
      'base_price': 15000,
      'compare_at_price': null,
      'image_url': null,
      'badge': null,
      'cook_time_minutes': null,
      'is_available': true,
      'is_featured': false,
      'sort_order': 10,
      'track_stock': true,
      'stock_quantity': 0,
      'stock_low_threshold': 5,
    }).toEntity();
    expect(menu.isStockOut, isTrue);
    expect(menu.isEffectivelyAvailable, isFalse);
    expect(menu.stockLabel, 'Habis');

    final option = MenuOptionDto.fromRow({
      'sort_order': 10,
      'price_delta_override': null,
      'name_override': null,
      'description_override': null,
      'options': {
        'id': 'option-ceker',
        'group_id': 'group-topping',
        'slug': 'ceker',
        'name': 'Ceker',
        'description': '',
        'price_delta': 5000,
        'icon_key': null,
        'tag': null,
        'is_recommended': false,
        'max_qty': 5,
        'sort_order': 10,
        'is_active': true,
        'stock_item_id': 'stock-ceker',
        'stock_items': {
          'id': 'stock-ceker',
          'name': 'Ceker',
          'track_stock': true,
          'quantity': 3,
          'low_threshold': 5,
        },
        'option_groups': {
          'id': 'group-topping',
          'slug': 'topping-tambahan',
          'name': 'Topping Tambahan',
          'type': 'multi',
          'sort_order': 10,
        },
      },
    }).toEntity();
    expect(option.stockItemId, 'stock-ceker');
    expect(option.stockLabel, 'Sisa 3');
    expect(option.isStockOut, isFalse);
  });

  testWidgets('halaman Stok mengelompokkan topping dan menu porsi', (
    tester,
  ) async {
    final repository = FakeOwnerRepository();
    await _pumpStock(tester, repository);

    expect(find.text('Stok Topping'), findsOneWidget);
    expect(find.text('Menu Porsi Tetap'), findsOneWidget);
    expect(find.text('Telur'), findsWidgets);
    expect(find.text('Sisa 3 · Menipis'), findsOneWidget);
    expect(find.text('Tanpa lacak stok'), findsOneWidget);
    expect(find.text('Paket Berdua'), findsOneWidget);
    expect(find.text('Sisa 8'), findsOneWidget);

    await tester.tap(find.byTooltip('Tambah stok Telur'));
    await tester.pumpAndSettle();
    expect(repository.actions, contains('adjustToppingStock:stock-telur:1'));
    expect(find.text('Sisa 4 · Menipis'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'ceker');
    await tester.pumpAndSettle();
    expect(find.text('Ceker'), findsOneWidget);
    expect(find.text('Paket Berdua'), findsNothing);
  });

  testWidgets('halaman Stok menampilkan gerbang sebelum migrasi', (
    tester,
  ) async {
    final base = fakeOwnerSnapshot();
    final repository = FakeOwnerRepository(
      snapshot: OwnerSnapshot(
        categories: base.categories,
        menus: base.menus,
        groups: base.groups,
        options: base.options,
        menuGroupLinks: base.menuGroupLinks,
        menuOptionLinks: base.menuOptionLinks,
        stockItems: const [],
        stockSchemaAvailable: false,
        outlet: base.outlet,
      ),
    );
    await _pumpStock(tester, repository);
    expect(find.text('Stok belum aktif di database'), findsOneWidget);
  });
}
