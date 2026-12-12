import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokuak/app/router/app_routes.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/address/presentation/providers/address_provider.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/cart/presentation/pages/cart_page.dart';
import 'package:lokuak/features/cart/presentation/providers/cart_provider.dart';
import 'package:lokuak/features/cart/presentation/widgets/cart_phone_card.dart';
import 'package:lokuak/features/orders/presentation/providers/orders_provider.dart';
import 'package:lokuak/features/profile/domain/entities/user_profile.dart';

import '../../helpers/auth_fakes.dart';
import '../../helpers/fake_cart_repository.dart';
import '../../helpers/fake_order_repository.dart';
import '../../helpers/test_fonts.dart';

const _userId = 'uuid-user';
const _phoneFieldLabel = 'Nomor Handphone / WhatsApp';

Finder _phoneField() => find.descendant(
  of: find.byType(CartPhoneCard),
  matching: find.byType(TextFormField),
);

FakeProfileRepository _profilesWithPhone(String? phone) =>
    FakeProfileRepository(
      profiles: {
        _userId: UserProfile(
          id: _userId,
          role: UserRole.user,
          createdAt: DateTime.utc(2026, 1, 1),
          fullName: 'Pengguna Uji',
          phone: phone,
        ),
      },
    );

Future<void> _pumpCartPage(
  WidgetTester tester, {
  required FakeProfileRepository profiles,
  required FakeOrderRepository orders,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final cartRepository = FakeCartRepository(
    basePrices: {'menu-fixture': 20000},
  );
  await cartRepository.addItem(menuId: 'menu-fixture', quantity: 1);

  final router = GoRouter(
    initialLocation: AppRoutes.cart,
    routes: [
      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) => const CartPage(),
      ),
      GoRoute(
        path: AppRoutes.qrisPayment,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Stub QRIS'))),
      ),
      GoRoute(
        path: AppRoutes.orderTracking,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Stub Tracking'))),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionProvider.overrideWithValue(
          const AuthSession(id: _userId, role: UserRole.user),
        ),
        profileRepositoryProvider.overrideWithValue(profiles),
        cartRepositoryProvider.overrideWithValue(cartRepository),
        orderRepositoryProvider.overrideWithValue(orders),
        primaryAddressProvider.overrideWithValue(null),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _showPhoneField(WidgetTester tester) async {
  await tester.ensureVisible(_phoneField());
  await tester.pumpAndSettle();
}

Future<void> _tapCheckout(WidgetTester tester) async {
  await tester.tap(find.text('Pesan Sekarang'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('nomor profil mengisi field handphone saat halaman dibuka', (
    tester,
  ) async {
    await _pumpCartPage(
      tester,
      profiles: _profilesWithPhone('081298765432'),
      orders: FakeOrderRepository(),
    );
    await _showPhoneField(tester);

    expect(find.text(_phoneFieldLabel), findsOneWidget);
    expect(
      find.text(
        'Nomor ini dipakai penjual untuk menghubungi Anda soal pesanan.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextFormField>(_phoneField()).controller?.text,
      '081298765432',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'nomor kosong ditolak dengan error field dan pesanan tidak dibuat',
    (tester) async {
      final orders = FakeOrderRepository();

      await _pumpCartPage(
        tester,
        profiles: _profilesWithPhone(null),
        orders: orders,
      );
      await _showPhoneField(tester);
      await _tapCheckout(tester);

      expect(find.text('Nomor handphone wajib diisi.'), findsOneWidget);
      expect(orders.createCalls, 0);
    },
  );

  testWidgets('nomor tidak valid ditolak dan pesanan tidak dibuat', (
    tester,
  ) async {
    final orders = FakeOrderRepository();

    await _pumpCartPage(
      tester,
      profiles: _profilesWithPhone(null),
      orders: orders,
    );
    await _showPhoneField(tester);
    await tester.enterText(_phoneField(), '0812');
    await tester.pump();
    await _tapCheckout(tester);

    expect(
      find.text(
        'Nomor handphone tidak valid. Gunakan nomor Indonesia yang aktif.',
      ),
      findsOneWidget,
    );
    expect(orders.createCalls, 0);
  });

  testWidgets(
    'nomor baru disimpan ke profil lalu pesanan dibuat dan pindah ke QRIS',
    (tester) async {
      final profiles = _profilesWithPhone(null);
      final orders = FakeOrderRepository();

      await _pumpCartPage(tester, profiles: profiles, orders: orders);
      await _showPhoneField(tester);
      await tester.enterText(_phoneField(), '081298765432');
      await tester.pump();
      await _tapCheckout(tester);

      expect(profiles.updatePhoneCalls, 1);
      expect(profiles.profiles[_userId]?.phone, '081298765432');
      expect(orders.createCalls, 1);
      expect(find.text('Stub QRIS'), findsOneWidget);
    },
  );

  testWidgets('nomor yang tidak berubah tidak ditulis ulang ke profil', (
    tester,
  ) async {
    final profiles = _profilesWithPhone('081298765432');
    final orders = FakeOrderRepository();

    await _pumpCartPage(tester, profiles: profiles, orders: orders);
    await _showPhoneField(tester);
    await _tapCheckout(tester);

    expect(profiles.updatePhoneCalls, 0);
    expect(orders.createCalls, 1);
    expect(find.text('Stub QRIS'), findsOneWidget);
  });

  testWidgets('320 dp + text scale 2.0 kartu nomor tampil tanpa overflow', (
    tester,
  ) async {
    await _pumpCartPage(
      tester,
      profiles: _profilesWithPhone('081298765432'),
      orders: FakeOrderRepository(),
      size: const Size(320, 844),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byType(CartPhoneCard),
      200,
      scrollable: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    await tester.pump();

    expect(find.byType(CartPhoneCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
