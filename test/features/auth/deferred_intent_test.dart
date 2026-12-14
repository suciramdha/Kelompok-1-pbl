import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/cart/presentation/providers/cart_provider.dart';
import 'package:lokuak/features/menu/presentation/models/menu_detail_model.dart';
import 'package:lokuak/features/menu/presentation/pages/menu_detail_page.dart';
import 'package:lokuak/features/menu/presentation/providers/menu_detail_provider.dart';

import '../../fixtures/catalog/menu_detail_fixture.dart';
import '../../helpers/auth_fakes.dart';
import '../../helpers/fake_cart_repository.dart';

void main() {
  testWidgets('guest tap tambah ke keranjang tidak lanjut tanpa sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseConfiguredProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
          menuDetailProvider('nuget-crispy').overrideWithValue(
            AsyncValue<MenuDetailModel?>.data(menuDetailById('nuget-crispy')),
          ),
          cartRepositoryProvider.overrideWithValue(
            FakeCartRepository(basePrices: {'menu-nuget-crispy': 10000}),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const MenuDetailPage(id: 'nuget-crispy'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MenuDetailPage)),
    );
    await container.read(cartProvider.future);

    await tester.tap(find.text('Tambah ke Keranjang'));
    await tester.pumpAndSettle();

    expect(container.read(cartProvider).value!.itemCount, 0);
    expect(find.text('Masuk ke Seblak Lokuak'), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
  });
}
