import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokuak/app/router/app_routes.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/address/domain/entities/saved_address.dart';
import 'package:lokuak/features/address/presentation/providers/address_provider.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/cart/presentation/pages/cart_page.dart';
import 'package:lokuak/features/cart/presentation/providers/cart_provider.dart';
import 'package:lokuak/features/cart/presentation/widgets/cart_checkout_bar.dart';
import 'package:lokuak/features/cart/presentation/widgets/cart_phone_card.dart';
import 'package:lokuak/features/orders/presentation/providers/orders_provider.dart';
import 'package:lokuak/features/profile/domain/entities/user_profile.dart';

import '../../fixtures/address/address_fixture.dart';
import '../../helpers/auth_fakes.dart';
import '../../helpers/fake_address_repository.dart';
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
  FakeCartRepository? cart,
  List<SavedAddress> addresses = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final cartRepository =
      cart ?? FakeCartRepository(basePrices: {'menu-fixture': 20000});
  if ((await cartRepository.fetchCart()).isEmpty) {
    await cartRepository.addItem(menuId: 'menu-fixture', quantity: 1);
  }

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
        path: AppRoutes.profileAddresses,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Stub Alamat'))),
      ),
      GoRoute(
        path: AppRoutes.profileAddressNew,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Stub Tambah Alamat'))),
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
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository(seed: addresses),
        ),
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

bool _checkoutEnabled(WidgetTester tester) =>
    tester.widget<CartCheckoutBar>(find.byType(CartCheckoutBar)).onCheckout !=
    null;

/// Profil yang menahan simpan nomor sampai test melepaskannya.
class _DelayedProfiles extends FakeProfileRepository {
  _DelayedProfiles({super.profiles});

  final Completer<void> gate = Completer<void>();

  @override
  Future<UserProfile> updatePhone({
    required String userId,
    required String phone,
  }) async {
    await gate.future;
    return super.updatePhone(userId: userId, phone: phone);
  }
}

FakeCartRepository _deliveryCart({
  String? addressId,
  Map<String, int> fees = const {'addr-home': 8000, 'addr-office': 12000},
}) {
  return FakeCartRepository(
    basePrices: {'menu-fixture': 20000},
    deliveryEnabled: true,
    deliveryFees: fees,
    initialFulfillment: 'delivery',
    initialAddressId: addressId,
  );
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

  testWidgets(
    'delivery memakai alamat utama, menuliskannya, dan quote tampil',
    (tester) async {
      final cart = _deliveryCart();
      await _pumpCartPage(
        tester,
        profiles: _profilesWithPhone('081298765432'),
        orders: FakeOrderRepository(),
        cart: cart,
        addresses: addressFixture,
        size: const Size(390, 1600),
      );

      expect(cart.storedAddressId, 'addr-home');
      expect(find.text('Rumah'), findsOneWidget);
      expect(find.text('Catatan untuk Driver'), findsOneWidget);
      expect(find.text('Ongkos Kirim'), findsOneWidget);
      expect(find.text('Rp 8.000'), findsOneWidget);
      expect(find.text('Jarak pengantaran sekitar 2,4 km'), findsOneWidget);
      expect(find.text('Rp 30.000'), findsNWidgets(2));
      expect(_checkoutEnabled(tester), isTrue);
    },
  );

  testWidgets('ganti alamat tersimpan menulis ulang dan meminta quote lagi', (
    tester,
  ) async {
    final cart = _deliveryCart(addressId: 'addr-home');
    await _pumpCartPage(
      tester,
      profiles: _profilesWithPhone('081298765432'),
      orders: FakeOrderRepository(),
      cart: cart,
      addresses: addressFixture,
      size: const Size(390, 1600),
    );

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Alamat Pengantaran'), findsOneWidget);
    await tester.tap(find.text('Kantor'));
    await tester.pumpAndSettle();

    expect(cart.storedAddressId, 'addr-office');
    expect(cart.setAddressCalls, ['addr-office']);
    expect(cart.previewCalls.last.addressId, 'addr-office');
    expect(find.text('Rp 12.000'), findsOneWidget);
    expect(find.text('Rp 34.000'), findsNWidgets(2));
  });

  testWidgets('ongkir gratis tampil sebagai Gratis', (tester) async {
    await _pumpCartPage(
      tester,
      profiles: _profilesWithPhone('081298765432'),
      orders: FakeOrderRepository(),
      cart: _deliveryCart(addressId: 'addr-home', fees: {'addr-home': 0}),
      addresses: addressFixture,
      size: const Size(390, 1600),
    );

    expect(find.text('Ongkos Kirim'), findsOneWidget);
    expect(find.text('Gratis'), findsOneWidget);
    expect(_checkoutEnabled(tester), isTrue);
  });

  testWidgets('tanpa alamat delivery terblokir dan ada jalan tambah alamat', (
    tester,
  ) async {
    await _pumpCartPage(
      tester,
      profiles: _profilesWithPhone('081298765432'),
      orders: FakeOrderRepository(),
      cart: _deliveryCart(),
      size: const Size(390, 1600),
    );

    expect(find.text('Alamat pengantaran belum dipilih'), findsOneWidget);
    expect(find.textContaining('Pilih alamat pengantaran'), findsOneWidget);
    expect(_checkoutEnabled(tester), isFalse);

    await tester.tap(find.text('Tambah Alamat'));
    await tester.pumpAndSettle();
    expect(find.text('Stub Tambah Alamat'), findsOneWidget);
  });

  testWidgets('luar radius menampilkan error quote dan memblokir checkout', (
    tester,
  ) async {
    final cart = _deliveryCart(addressId: 'addr-home');
    cart.previewErrorsByAddress['addr-home'] = checkoutFailureForServerMessage(
      'delivery_out_of_range',
    )!;
    await _pumpCartPage(
      tester,
      profiles: _profilesWithPhone('081298765432'),
      orders: FakeOrderRepository(),
      cart: cart,
      addresses: addressFixture,
      size: const Size(390, 1600),
    );

    expect(find.textContaining('luar jangkauan'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.text('Total Akhir'), findsNothing);
    expect(_checkoutEnabled(tester), isFalse);
  });

  testWidgets('pick up tanpa kartu alamat, ongkir, dan teks driver', (
    tester,
  ) async {
    final cart = FakeCartRepository(
      basePrices: {'menu-fixture': 20000},
      deliveryEnabled: true,
      initialFulfillment: 'pickup',
      initialAddressId: 'addr-home',
    );
    await _pumpCartPage(
      tester,
      profiles: _profilesWithPhone('081298765432'),
      orders: FakeOrderRepository(),
      cart: cart,
      addresses: addressFixture,
      size: const Size(390, 1600),
    );

    expect(cart.previewCalls.last.fulfillment, 'pickup');
    expect(cart.previewCalls.last.addressId, isNull);
    expect(find.text('Rumah'), findsNothing);
    expect(find.text('Ongkos Kirim'), findsNothing);
    expect(
      find.textContaining(RegExp('driver', caseSensitive: false)),
      findsNothing,
    );
    expect(find.text('Bayar saat mengambil pesanan di outlet'), findsOneWidget);
    expect(find.text('Rp 22.000'), findsNWidgets(2));
    expect(_checkoutEnabled(tester), isTrue);
  });

  testWidgets('delivery mati tampil nonaktif', (tester) async {
    final cart = FakeCartRepository(basePrices: {'menu-fixture': 20000});
    await _pumpCartPage(
      tester,
      profiles: _profilesWithPhone('081298765432'),
      orders: FakeOrderRepository(),
      cart: cart,
      addresses: addressFixture,
      size: const Size(390, 1600),
    );

    expect(find.text('Delivery belum tersedia'), findsOneWidget);
    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();
    expect(cart.storedFulfillment, isNull);
    expect(find.text('Catatan untuk Driver'), findsNothing);
  });

  testWidgets('ketukan ganda selama nomor disimpan hanya satu pesanan', (
    tester,
  ) async {
    final profiles = _DelayedProfiles(
      profiles: {
        _userId: UserProfile(
          id: _userId,
          role: UserRole.user,
          createdAt: DateTime.utc(2026, 1, 1),
          fullName: 'Pengguna Uji',
        ),
      },
    );
    final orders = FakeOrderRepository();
    await _pumpCartPage(tester, profiles: profiles, orders: orders);
    await _showPhoneField(tester);
    await tester.enterText(_phoneField(), '081298765432');
    await tester.pump();

    await tester.tap(find.text('Pesan Sekarang'));
    await tester.pump();
    await tester.tap(find.text('Pesan Sekarang'));
    await tester.pump();
    expect(orders.createCalls, 0);

    profiles.gate.complete();
    await tester.pumpAndSettle();

    expect(profiles.updatePhoneCalls, 1);
    expect(orders.createCalls, 1);
    expect(find.text('Stub QRIS'), findsOneWidget);
  });
}
