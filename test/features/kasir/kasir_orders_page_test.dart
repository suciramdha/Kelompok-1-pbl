import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/core/ui/app_category_chip.dart';
import 'package:lokuak/features/kasir/domain/entities/kasir_pickup_payment.dart';
import 'package:lokuak/features/kasir/domain/repositories/kasir_repository.dart';
import 'package:lokuak/features/kasir/presentation/pages/kasir_order_detail_page.dart';
import 'package:lokuak/features/kasir/presentation/pages/kasir_orders_page.dart';
import 'package:lokuak/features/kasir/presentation/providers/kasir_providers.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order_item.dart';

import '../../helpers/test_fonts.dart';

class _FakeKasirRepository implements KasirRepository {
  _FakeKasirRepository(this.orders, {this.streamFactory});

  final List<PlacedOrder> orders;
  final Stream<List<PlacedOrder>> Function()? streamFactory;
  String? confirmedPaymentOrderId;

  @override
  Stream<List<PlacedOrder>> watchOrders() =>
      streamFactory != null ? streamFactory!() : Stream.value(orders);

  @override
  Future<void> confirmPayment(String orderId) async {
    confirmedPaymentOrderId = orderId;
  }

  @override
  Future<void> confirmPickupPayment(
    String orderId, {
    required KasirPickupPaymentMethod method,
    int? cashTendered,
  }) async {}

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {}
}

PlacedOrder _order({
  required String id,
  required String orderNumber,
  required String status,
  required String paymentStatus,
  required String customerName,
  required String itemName,
  required DateTime createdAt,
}) {
  return PlacedOrder(
    id: id,
    orderNumber: orderNumber,
    status: status,
    paymentStatus: paymentStatus,
    paymentMethod: 'qris',
    fulfillment: 'pickup',
    customerName: customerName,
    subtotal: 15000,
    deliveryFee: 0,
    serviceFee: 0,
    total: 15000,
    createdAt: createdAt,
    updatedAt: createdAt,
    items: [
      PlacedOrderItem(
        id: 'item-$id',
        menuId: 'menu-$id',
        nameSnapshot: itemName,
        unitPriceSnapshot: 15000,
        quantity: 1,
        isCustomize: false,
        lineTotal: 15000,
        createdAt: createdAt,
      ),
    ],
  );
}

List<PlacedOrder> _orders() {
  final now = DateTime.now();
  final todayAt11 = DateTime(now.year, now.month, now.day, 11);
  final todayAt10 = DateTime(now.year, now.month, now.day, 10);
  final yesterdayAt10 = DateTime(now.year, now.month, now.day - 1, 10);
  final twoDaysAgoAt10 = DateTime(now.year, now.month, now.day - 2, 10);
  return [
    _order(
      id: 'order-unpaid',
      orderNumber: 'SLK-102',
      status: 'confirmed',
      paymentStatus: 'unpaid',
      customerName: 'Ayu Lestari',
      itemName: 'Seblak Original',
      createdAt: todayAt11,
    ),
    _order(
      id: 'order-cooking',
      orderNumber: 'SLK-101',
      status: 'cooking',
      paymentStatus: 'paid',
      customerName: 'Bu Sari',
      itemName: 'Seblak Original',
      createdAt: todayAt10,
    ),
    _order(
      id: 'order-yesterday',
      orderNumber: 'SLK-090',
      status: 'completed',
      paymentStatus: 'paid',
      customerName: 'Pak Dedi',
      itemName: 'Mie Rawit Hijau',
      createdAt: yesterdayAt10,
    ),
    _order(
      id: 'order-cancelled',
      orderNumber: 'SLK-080',
      status: 'cancelled',
      paymentStatus: 'unpaid',
      customerName: 'Mbak Rina',
      itemName: 'Seblak Couple',
      createdAt: twoDaysAgoAt10,
    ),
  ];
}

Future<void> _pumpOrders(
  WidgetTester tester,
  _FakeKasirRepository repository, {
  Size size = const Size(390, 2600),
  double textScale = 1,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = GoRouter(
    initialLocation: '/kasir/orders',
    routes: [
      GoRoute(
        path: '/kasir/orders',
        builder: (context, state) => const KasirOrdersPage(),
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
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [kasirRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Future<void> _tapChip(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.widgetWithText(AppCategoryChip, label));
  await tester.pump();
  await tester.tap(find.widgetWithText(AppCategoryChip, label));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('kemarin dan dibatalkan tampil di daftar semua tanggal', (
    tester,
  ) async {
    await _pumpOrders(tester, _FakeKasirRepository(_orders()));

    expect(find.text('Pesanan'), findsWidgets);
    expect(find.text('#SLK-102'), findsOneWidget);
    expect(find.text('#SLK-101'), findsOneWidget);
    expect(find.text('#SLK-090'), findsOneWidget);
    expect(find.text('#SLK-080'), findsOneWidget);
    expect(find.text('Pak Dedi'), findsOneWidget);
    expect(find.text('Mbak Rina'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pencarian menyaring nama pelanggan dan menu', (tester) async {
    await _pumpOrders(tester, _FakeKasirRepository(_orders()));

    await tester.enterText(find.byType(TextFormField), 'Dedi');
    await tester.pumpAndSettle();
    expect(find.text('#SLK-090'), findsOneWidget);
    expect(find.text('#SLK-102'), findsNothing);
    expect(find.text('#SLK-080'), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'Couple');
    await tester.pumpAndSettle();
    expect(find.text('#SLK-080'), findsOneWidget);
    expect(find.text('#SLK-090'), findsNothing);
  });

  testWidgets('chip Dibatalkan dan Belum Bayar mengikuti status operasional', (
    tester,
  ) async {
    await _pumpOrders(tester, _FakeKasirRepository(_orders()));

    await _tapChip(tester, 'Dibatalkan');
    expect(find.text('#SLK-080'), findsOneWidget);
    expect(find.text('#SLK-102'), findsNothing);
    expect(find.text('#SLK-101'), findsNothing);
    expect(find.text('#SLK-090'), findsNothing);

    await _tapChip(tester, 'Belum Bayar');
    expect(find.text('#SLK-102'), findsOneWidget);
    expect(find.text('#SLK-080'), findsNothing);

    await _tapChip(tester, 'Dimasak');
    expect(find.text('#SLK-101'), findsOneWidget);
    expect(find.text('#SLK-102'), findsNothing);

    await _tapChip(tester, 'Semua');
    expect(find.text('#SLK-090'), findsOneWidget);
    expect(find.text('#SLK-080'), findsOneWidget);
  });

  testWidgets('tanpa hasil memberi reset Tampilkan Semua', (tester) async {
    await _pumpOrders(tester, _FakeKasirRepository(_orders()));

    await tester.enterText(find.byType(TextFormField), 'tidakada');
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada pesanan yang cocok'), findsOneWidget);
    expect(find.text('Belum ada pesanan'), findsNothing);

    await tester.tap(find.text('Tampilkan Semua'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada pesanan yang cocok'), findsNothing);
    expect(find.text('#SLK-102'), findsOneWidget);
    expect(find.text('#SLK-080'), findsOneWidget);
  });

  testWidgets('kosong tanpa pesanan berbeda dari tanpa hasil', (tester) async {
    await _pumpOrders(tester, _FakeKasirRepository(const []));

    expect(find.text('Belum ada pesanan'), findsOneWidget);
    expect(find.text('Tidak ada pesanan yang cocok'), findsNothing);
    expect(find.text('Tampilkan Semua'), findsNothing);
  });

  testWidgets('loading tampil dengan teks semantik', (tester) async {
    await _pumpOrders(
      tester,
      _FakeKasirRepository(
        const [],
        streamFactory: () => Stream<List<PlacedOrder>>.empty(),
      ),
      settle: false,
    );
    expect(find.textContaining('Memuat daftar pesanan kasir'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('error tampil dengan Coba Lagi', (tester) async {
    await _pumpOrders(
      tester,
      _FakeKasirRepository(
        const [],
        streamFactory: () =>
            Stream<List<PlacedOrder>>.error(const NetworkFailure()),
      ),
    );

    expect(find.text('Pesanan gagal dimuat'), findsOneWidget);
    expect(
      find.text('Tidak dapat terhubung. Periksa internet lalu coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail pesanan kemarin ditemukan dari daftar penuh', (
    tester,
  ) async {
    final orders = _orders();
    final yesterday = orders.firstWhere(
      (order) => order.id == 'order-yesterday',
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kasirRepositoryProvider.overrideWithValue(
            _FakeKasirRepository(orders),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: KasirOrderDetailPage(orderId: yesterday.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pesanan Selesai'), findsOneWidget);
    expect(find.text('Pesanan tidak ditemukan'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 dp + text scale 2.0 tanpa overflow', (tester) async {
    await _pumpOrders(
      tester,
      _FakeKasirRepository(_orders()),
      size: const Size(320, 700),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
