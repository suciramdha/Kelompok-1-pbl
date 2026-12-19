import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/kasir/domain/entities/kasir_pickup_payment.dart';
import 'package:lokuak/features/kasir/domain/repositories/kasir_repository.dart';
import 'package:lokuak/features/kasir/presentation/pages/kasir_payment_page.dart';
import 'package:lokuak/features/kasir/presentation/providers/kasir_providers.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order_item.dart';

import '../../helpers/test_fonts.dart';

class _FakeKasirRepository implements KasirRepository {
  _FakeKasirRepository(this.orders);

  final List<PlacedOrder> orders;
  final List<
    ({String orderId, KasirPickupPaymentMethod method, int? cashTendered})
  >
  pickupPayments = [];
  Object? pickupError;
  Completer<void>? pickupCompleter;

  @override
  Stream<List<PlacedOrder>> watchOrders() => Stream.value(orders);

  @override
  Future<void> confirmPayment(String orderId) async {}

  @override
  Future<void> confirmPickupPayment(
    String orderId, {
    required KasirPickupPaymentMethod method,
    int? cashTendered,
  }) async {
    pickupPayments.add((
      orderId: orderId,
      method: method,
      cashTendered: cashTendered,
    ));
    if (pickupError != null) throw pickupError!;
    await pickupCompleter?.future;
  }

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {}
}

PlacedOrder _order({
  required String id,
  String status = 'ready',
  String paymentStatus = 'unpaid',
  String paymentMethod = 'cash',
  String fulfillment = 'pickup',
  String customerName = 'Ayu Lestari',
  String itemName = 'Seblak Original',
  int total = 14000,
  required DateTime createdAt,
}) {
  return PlacedOrder(
    id: id,
    orderNumber: 'SLK-$id',
    status: status,
    paymentStatus: paymentStatus,
    paymentMethod: paymentMethod,
    fulfillment: fulfillment,
    customerName: customerName,
    subtotal: total,
    deliveryFee: fulfillment == 'delivery' ? 8000 : 0,
    serviceFee: 0,
    total: total,
    createdAt: createdAt,
    updatedAt: createdAt,
    items: [
      PlacedOrderItem(
        id: 'item-$id',
        menuId: 'menu-$id',
        nameSnapshot: itemName,
        unitPriceSnapshot: total,
        quantity: 1,
        isCustomize: false,
        lineTotal: total,
        createdAt: createdAt,
      ),
    ],
  );
}

List<PlacedOrder> _orders() => [
  _order(
    id: 'baru',
    createdAt: DateTime(2026, 12, 19, 21),
    customerName: 'Bima',
    itemName: 'Mie Rawit',
  ),
  _order(
    id: 'lama',
    paymentStatus: 'waiting_confirmation',
    paymentMethod: 'qris',
    createdAt: DateTime(2026, 12, 19, 19),
    total: 22000,
  ),
  _order(
    id: 'delivery',
    fulfillment: 'delivery',
    status: 'delivering',
    createdAt: DateTime(2026, 12, 19, 18),
  ),
  _order(
    id: 'lunas',
    paymentStatus: 'paid',
    createdAt: DateTime(2026, 12, 19, 17),
  ),
  _order(
    id: 'batal',
    status: 'cancelled',
    createdAt: DateTime(2026, 12, 19, 16),
  ),
  _order(
    id: 'selesai-belum',
    status: 'completed',
    createdAt: DateTime(2026, 12, 19, 20),
    customerName: 'Citra',
  ),
];

Future<void> _pump(
  WidgetTester tester,
  _FakeKasirRepository repository, {
  String? initialOrderId,
  Size size = const Size(390, 2600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    initialLocation: initialOrderId == null
        ? '/kasir/payment'
        : '/kasir/payment?order=$initialOrderId',
    routes: [
      GoRoute(
        path: '/kasir/payment',
        builder: (context, state) => KasirPaymentPage(
          initialOrderId: state.uri.queryParameters['order'],
        ),
      ),
      GoRoute(
        path: '/kasir/:id',
        builder: (context, state) =>
            Scaffold(body: Text('Detail ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/kasir',
        builder: (context, state) => const Scaffold(body: Text('Dashboard')),
      ),
      GoRoute(
        path: '/kasir/orders',
        builder: (context, state) => const Scaffold(body: Text('Pesanan')),
      ),
      GoRoute(
        path: '/kasir/history',
        builder: (context, state) => const Scaffold(body: Text('Riwayat')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [kasirRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

bool _buttonEnabled(WidgetTester tester, String label) {
  final button = tester.widget<FilledButton>(
    find.ancestor(of: find.text(label), matching: find.byType(FilledButton)),
  );
  return button.onPressed != null;
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('hanya pickup belum lunas, terlama dulu, filter dan cari', (
    tester,
  ) async {
    await _pump(tester, _FakeKasirRepository(_orders()));

    expect(find.text('#SLK-lama'), findsOneWidget);
    expect(find.text('#SLK-selesai-belum'), findsOneWidget);
    expect(find.text('#SLK-baru'), findsOneWidget);
    expect(find.text('#SLK-delivery'), findsNothing);
    expect(find.text('#SLK-lunas'), findsNothing);
    expect(find.text('#SLK-batal'), findsNothing);
    expect(
      tester.getTopLeft(find.text('#SLK-lama')).dy,
      lessThan(tester.getTopLeft(find.text('#SLK-selesai-belum')).dy),
    );
    expect(
      tester.getTopLeft(find.text('#SLK-selesai-belum')).dy,
      lessThan(tester.getTopLeft(find.text('#SLK-baru')).dy),
    );

    await tester.tap(find.text('Awal QRIS'));
    await tester.pumpAndSettle();
    expect(find.text('#SLK-lama'), findsOneWidget);
    expect(find.text('#SLK-baru'), findsNothing);

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Mie Rawit');
    await tester.pumpAndSettle();
    expect(find.text('#SLK-baru'), findsOneWidget);
    expect(find.text('#SLK-lama'), findsNothing);
  });

  testWidgets('filter terakhir terlihat penuh di layar sempit', (tester) async {
    await _pump(
      tester,
      _FakeKasirRepository(_orders()),
      size: const Size(320, 900),
    );

    final waitingFilter = find.text('Menunggu Konfirmasi');
    expect(waitingFilter, findsOneWidget);
    expect(tester.getRect(waitingFilter).right, lessThanOrEqualTo(320));
    expect(tester.getRect(waitingFilter).left, greaterThanOrEqualTo(0));

    await tester.tap(waitingFilter);
    await tester.pumpAndSettle();
    expect(find.text('#SLK-lama'), findsOneWidget);
    expect(find.text('#SLK-baru'), findsNothing);
  });

  testWidgets('judul metode tidak tertutup header saat meja digulir', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeKasirRepository(_orders()),
      initialOrderId: 'lama',
      size: const Size(390, 700),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -260));
    await tester.pumpAndSettle();

    final header = find.byKey(const ValueKey('kasir-payment-header'));
    final title = find.byKey(const ValueKey('kasir-payment-method-title'));
    expect(title, findsOneWidget);
    if (header.evaluate().isNotEmpty) {
      final headerRect = tester.getRect(header);
      final titleRect = tester.getRect(title);
      expect(
        titleRect.top >= headerRect.bottom - 1 ||
            titleRect.bottom <= headerRect.top + 1,
        isTrue,
      );
    }
  });

  testWidgets('poster QRIS statis tampil dan verifikasi eksplisit', (
    tester,
  ) async {
    final repository = _FakeKasirRepository(_orders());
    await _pump(tester, repository, initialOrderId: 'lama');

    final qrisImage = find.byKey(const ValueKey('qris-static-image'));
    expect(qrisImage, findsOneWidget);
    final image = tester.widget<Image>(qrisImage);
    expect(image.image, isA<AssetImage>());
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/qris_static_merchant.png',
    );
    expect(image.fit, BoxFit.contain);
    expect(find.textContaining('belum dipasang'), findsNothing);
    expect(find.textContaining('Menunggu gambar'), findsNothing);
    expect(find.textContaining('belum bisa discan'), findsNothing);
    expect(_buttonEnabled(tester, 'Tandai Lunas'), isFalse);

    await tester.tap(
      find.text('Uang sudah masuk dan nominalnya sama di aplikasi merchant'),
    );
    await tester.pumpAndSettle();
    expect(_buttonEnabled(tester, 'Tandai Lunas'), isTrue);

    await tester.tap(find.text('Tandai Lunas'));
    await tester.pumpAndSettle();
    expect(find.text('Tandai pembayaran lunas?'), findsOneWidget);
    expect(find.text('Metode akhir: QRIS statis'), findsOneWidget);
    await tester.tap(find.text('Ya, Lunas'));
    await tester.pumpAndSettle();

    expect(repository.pickupPayments, hasLength(1));
    expect(repository.pickupPayments.single.orderId, 'lama');
    expect(
      repository.pickupPayments.single.method,
      KasirPickupPaymentMethod.qrisStatic,
    );
    expect(repository.pickupPayments.single.cashTendered, isNull);
  });

  testWidgets('metode akhir bisa berubah ke tunai dan kembalian dihitung', (
    tester,
  ) async {
    final repository = _FakeKasirRepository(_orders());
    await _pump(tester, repository, initialOrderId: 'lama');

    await tester.tap(find.text('Tunai'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '20000');
    await tester.pumpAndSettle();
    expect(find.text('Uang kurang Rp 2.000.'), findsOneWidget);
    expect(_buttonEnabled(tester, 'Tandai Lunas'), isFalse);

    await tester.tap(find.text('Rp 50.000'));
    await tester.pumpAndSettle();
    expect(find.text('Kembalian Rp 28.000.'), findsOneWidget);
    expect(_buttonEnabled(tester, 'Tandai Lunas'), isTrue);

    await tester.tap(find.text('Tandai Lunas'));
    await tester.pumpAndSettle();
    expect(find.text('Metode akhir: Tunai'), findsOneWidget);
    expect(find.text('Uang diterima: Rp 50.000'), findsOneWidget);
    expect(find.text('Kembalian: Rp 28.000'), findsOneWidget);
    await tester.tap(find.text('Ya, Lunas'));
    await tester.pumpAndSettle();

    expect(
      repository.pickupPayments.single.method,
      KasirPickupPaymentMethod.cash,
    );
    expect(repository.pickupPayments.single.cashTendered, 50000);
  });

  testWidgets('uang pas tunai bisa lunas', (tester) async {
    final repository = _FakeKasirRepository(_orders());
    await _pump(tester, repository, initialOrderId: 'baru');

    await tester.tap(find.text('Uang Pas'));
    await tester.pumpAndSettle();
    expect(find.text('Kembalian Rp 0.'), findsOneWidget);
    expect(_buttonEnabled(tester, 'Tandai Lunas'), isTrue);
  });

  testWidgets('backend belum diterapkan tidak pura-pura lunas', (tester) async {
    final repository = _FakeKasirRepository(_orders())
      ..pickupError = const BackendUnavailable();
    await _pump(tester, repository, initialOrderId: 'baru');

    await tester.tap(find.text('Uang Pas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai Lunas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, Lunas'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Backend pembayaran pickup belum diterapkan'),
      findsOneWidget,
    );
    expect(find.textContaining('belum ditandai lunas'), findsOneWidget);
    expect(find.text('Pembayaran Pickup'), findsOneWidget);
  });

  testWidgets('double submit hanya mengirim sekali', (tester) async {
    final completer = Completer<void>();
    final repository = _FakeKasirRepository(_orders())
      ..pickupCompleter = completer;
    await _pump(tester, repository, initialOrderId: 'baru');

    await tester.tap(find.text('Uang Pas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai Lunas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, Lunas'));
    await tester.pump();
    await tester.tap(find.text('Tandai Lunas'), warnIfMissed: false);
    await tester.pump();

    expect(repository.pickupPayments, hasLength(1));
    completer.complete();
    await tester.pumpAndSettle();
  });
}
