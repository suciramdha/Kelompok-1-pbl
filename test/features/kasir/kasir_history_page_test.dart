import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/core/ui/app_category_chip.dart';
import 'package:lokuak/core/ui/app_button.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/kasir/domain/entities/kasir_pickup_payment.dart';
import 'package:lokuak/features/kasir/domain/repositories/kasir_repository.dart';
import 'package:lokuak/features/kasir/presentation/pages/kasir_history_page.dart';
import 'package:lokuak/features/kasir/presentation/pages/kasir_order_detail_page.dart';
import 'package:lokuak/features/kasir/presentation/providers/kasir_providers.dart';
import 'package:lokuak/features/orders/domain/entities/order_status_change.dart';
import 'package:lokuak/features/orders/domain/entities/payment_attempt.dart';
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
  required String status,
  required String paymentStatus,
  String paymentMethod = 'cash',
  String fulfillment = 'pickup',
  String customerName = 'Ayu Lestari',
  String itemName = 'Seblak Original',
  int total = 14000,
  DateTime? createdAt,
  DateTime? updatedAt,
  List<PaymentAttempt> payments = const [],
  List<OrderStatusChange> statusHistory = const [],
}) {
  final created = createdAt ?? DateTime(2026, 12, 16, 20);
  return PlacedOrder(
    id: id,
    orderNumber: 'SLK-$id',
    status: status,
    paymentStatus: paymentStatus,
    paymentMethod: paymentMethod,
    fulfillment: fulfillment,
    customerName: customerName,
    subtotal: total,
    deliveryFee: 0,
    serviceFee: 0,
    total: total,
    createdAt: created,
    updatedAt: updatedAt ?? created,
    payments: payments,
    statusHistory: statusHistory,
    items: [
      PlacedOrderItem(
        id: 'item-$id',
        menuId: 'menu-$id',
        nameSnapshot: itemName,
        unitPriceSnapshot: total,
        quantity: 1,
        isCustomize: false,
        lineTotal: total,
        createdAt: created,
      ),
    ],
  );
}

List<PlacedOrder> _orders() => [
  _order(id: 'aktif', status: 'cooking', paymentStatus: 'paid'),
  _order(
    id: 'selesai-lunas',
    status: 'completed',
    paymentStatus: 'paid',
    paymentMethod: 'qris',
    total: 22000,
    updatedAt: DateTime(2026, 12, 16, 22),
  ),
  _order(
    id: 'selesai-belum',
    status: 'completed',
    paymentStatus: 'unpaid',
    customerName: 'Bu Sari',
    itemName: 'Mie Rawit Hijau',
    updatedAt: DateTime(2026, 12, 16, 21),
  ),
  _order(
    id: 'batal-lunas',
    status: 'cancelled',
    paymentStatus: 'paid',
    customerName: 'Pak Dedi',
    itemName: 'Seblak Couple',
    total: 50000,
    updatedAt: DateTime(2026, 12, 15, 21),
  ),
];

Future<void> _pump(
  WidgetTester tester,
  _FakeKasirRepository repository, {
  Size size = const Size(390, 2600),
  double textScale = 1,
  bool settle = true,
  UserRole role = UserRole.kasir,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    initialLocation: '/kasir/history',
    routes: [
      GoRoute(
        path: '/kasir/history',
        builder: (context, state) => const KasirHistoryPage(),
      ),
      GoRoute(
        path: '/kasir/payment',
        builder: (context, state) =>
            const Scaffold(body: Text('Halaman Bayar pickup')),
      ),
      GoRoute(
        path: '/kasir/orders',
        builder: (context, state) =>
            const Scaffold(body: Text('Pesanan aktif')),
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
        path: '/owner',
        builder: (context, state) =>
            const Scaffold(body: Text('Ringkasan Owner')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        kasirRepositoryProvider.overrideWithValue(repository),
        sessionProvider.overrideWithValue(
          AuthSession(id: 'staff-1', email: 'staff@lokuak.dev', role: role),
        ),
      ],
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

Future<void> _pumpDetail(
  WidgetTester tester,
  _FakeKasirRepository repository,
  String id,
) async {
  tester.view.physicalSize = const Size(390, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [kasirRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        theme: AppTheme.light,
        home: KasirOrderDetailPage(orderId: id),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('banner kembali ke owner hanya tampil untuk owner', (
    tester,
  ) async {
    await _pump(tester, _FakeKasirRepository(_orders()), role: UserRole.owner);
    expect(find.text('Mode Kasir Owner'), findsOneWidget);
    expect(find.text('Kembali ke Owner'), findsOneWidget);

    await tester.tap(find.text('Kembali ke Owner'));
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan Owner'), findsOneWidget);

    await _pump(tester, _FakeKasirRepository(_orders()));
    expect(find.text('Mode Kasir Owner'), findsNothing);
    expect(find.text('Kembali ke Owner'), findsNothing);
  });

  testWidgets('hanya selesai dan batal, ringkasan tidak menghitung batal', (
    tester,
  ) async {
    await _pump(tester, _FakeKasirRepository(_orders()));

    expect(find.text('#SLK-aktif'), findsNothing);
    expect(find.text('#SLK-selesai-lunas'), findsOneWidget);
    expect(find.text('#SLK-selesai-belum'), findsOneWidget);
    expect(find.text('#SLK-batal-lunas'), findsOneWidget);
    expect(find.text('Pesanan selesai'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    expect(find.text('Rp 22.000'), findsWidgets);
    expect(find.text('Rp 72.000'), findsNothing);
    expect(find.text('PENGAMBILAN'), findsNWidgets(3));
    expect(find.text('PEMBAYARAN'), findsNWidgets(3));
    expect(find.text('STATUS BAYAR'), findsNWidgets(3));
    expect(find.text('Pickup'), findsNWidgets(3));
    expect(find.text('Tunai'), findsNWidgets(2));
    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('Lunas'), findsNWidgets(2));
    expect(find.text('Belum lunas'), findsOneWidget);
    expect(find.textContaining('•'), findsNothing);
    expect(find.text('Detail Pesanan'), findsNWidgets(3));
    for (final label in [
      'Dashboard',
      'Pesanan',
      'Bayar',
      'Status',
      'Riwayat',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'card ledger selesai lunas dan batal belum lunas membuka detail',
    (tester) async {
      await _pump(
        tester,
        _FakeKasirRepository([
          _order(
            id: 'selesai-ledger',
            status: 'completed',
            paymentStatus: 'paid',
            paymentMethod: 'qris',
            fulfillment: 'delivery',
            customerName: 'Pelanggan Dengan Nama Yang Sangat Panjang Sekali',
            total: 123456789,
            updatedAt: DateTime(2026, 12, 20, 2, 28),
          ),
          _order(
            id: 'batal-ledger',
            status: 'cancelled',
            paymentStatus: 'unpaid',
            updatedAt: DateTime(2026, 12, 19, 22, 38),
          ),
        ]),
        size: const Size(320, 1200),
      );

      expect(find.text('Selesai'), findsWidgets);
      expect(find.text('Dibatalkan'), findsWidgets);
      expect(find.text('Delivery'), findsOneWidget);
      expect(find.text('Pickup'), findsOneWidget);
      expect(find.text('QRIS'), findsOneWidget);
      expect(find.text('Tunai'), findsOneWidget);
      expect(find.text('Lunas'), findsOneWidget);
      expect(find.text('Belum lunas'), findsOneWidget);
      expect(find.textContaining('•'), findsNothing);
      expect(
        find.byKey(const ValueKey('kasir-history-status-rail-selesai-ledger')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('kasir-history-status-rail-batal-ledger')),
        findsOneWidget,
      );

      final statusFinder = find.byKey(
        const ValueKey('kasir-history-status-selesai-ledger'),
      );
      final totalFinder = find.byKey(
        const ValueKey('kasir-history-total-selesai-ledger'),
      );
      final cancelledTotalFinder = find.byKey(
        const ValueKey('kasir-history-total-batal-ledger'),
      );
      final detailButtonFinder = find.byType(AppButton).first;
      expect(statusFinder, findsOneWidget);
      expect(totalFinder, findsOneWidget);
      expect(cancelledTotalFinder, findsOneWidget);
      final detailButtonRight = tester.getTopRight(detailButtonFinder).dx;
      expect(
        tester.getTopRight(statusFinder).dx,
        closeTo(detailButtonRight, 0.5),
      );
      expect(
        tester.getTopRight(totalFinder).dx,
        closeTo(detailButtonRight, 0.5),
      );
      expect(
        tester.widget<Text>(totalFinder).style?.color,
        AppTheme.light.colorScheme.primary,
      );
      expect(
        tester.widget<Text>(cancelledTotalFinder).style?.color,
        AppTheme.light.colorScheme.onSurfaceVariant,
      );

      final detailButtons = find.text('Detail Pesanan');
      expect(detailButtons, findsNWidgets(2));
      expect(tester.getSize(detailButtons.first).height, lessThanOrEqualTo(38));
      expect(tester.takeException(), isNull);

      await tester.tap(detailButtons.first);
      await tester.pumpAndSettle();
      expect(find.text('Detail selesai-ledger'), findsOneWidget);
    },
  );

  testWidgets('card ledger menunggu konfirmasi tanpa dot pemisah', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeKasirRepository([
        _order(
          id: 'menunggu-konfirmasi',
          status: 'completed',
          paymentStatus: 'waiting_confirmation',
          paymentMethod: 'qris',
        ),
      ]),
      size: const Size(320, 900),
    );

    expect(find.text('Menunggu konfirmasi'), findsOneWidget);
    expect(find.text('Detail Pesanan'), findsOneWidget);
    expect(find.textContaining('•'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter dan pencarian mengubah daftar serta ringkasan', (
    tester,
  ) async {
    await _pump(tester, _FakeKasirRepository(_orders()));

    await tester.tap(find.widgetWithText(AppCategoryChip, 'Dibatalkan'));
    await tester.pumpAndSettle();
    expect(find.text('#SLK-batal-lunas'), findsOneWidget);
    expect(find.text('#SLK-selesai-lunas'), findsNothing);
    expect(find.text('Rp 0'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppCategoryChip, 'Semua'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Rawit');
    await tester.pumpAndSettle();
    expect(find.text('#SLK-selesai-belum'), findsOneWidget);
    expect(find.text('#SLK-selesai-lunas'), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'tidakada');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada riwayat yang cocok'), findsOneWidget);
    await tester.tap(find.text('Tampilkan Semua'));
    await tester.pumpAndSettle();
    expect(find.text('#SLK-selesai-lunas'), findsOneWidget);
  });

  testWidgets('ganti filter kembali ke atas dan bar filter opak', (
    tester,
  ) async {
    final orders = [
      for (var i = 0; i < 8; i++)
        _order(
          id: 'selesai-$i',
          status: 'completed',
          paymentStatus: 'paid',
          updatedAt: DateTime(2026, 12, 16, 22 - i),
        ),
      _order(
        id: 'batal-1',
        status: 'cancelled',
        paymentStatus: 'unpaid',
        updatedAt: DateTime(2026, 12, 15, 22),
      ),
      _order(
        id: 'batal-2',
        status: 'cancelled',
        paymentStatus: 'unpaid',
        updatedAt: DateTime(2026, 12, 15, 21),
      ),
    ];
    await _pump(
      tester,
      _FakeKasirRepository(orders),
      size: const Size(390, 700),
    );

    final scrollable = find.descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );

    final filterBackgrounds = find
        .ancestor(
          of: find.widgetWithText(AppCategoryChip, 'Semua'),
          matching: find.byType(ColoredBox),
        )
        .evaluate()
        .map((element) => (element.widget as ColoredBox).color);
    expect(filterBackgrounds, contains(AppTheme.light.colorScheme.surface));

    await tester.tap(find.widgetWithText(AppCategoryChip, 'Dibatalkan'));
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(scrollable).position.pixels, 0);
  });

  testWidgets('Bayar membuka halaman pickup, Status belum tersedia', (
    tester,
  ) async {
    await _pump(tester, _FakeKasirRepository(_orders()));

    await tester.tap(find.text('Status'));
    await tester.pump();
    expect(find.text('Halaman Status belum tersedia.'), findsOneWidget);

    await tester.tap(find.text('Bayar'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman Bayar pickup'), findsOneWidget);
  });

  testWidgets('kosong jujur', (tester) async {
    await _pump(tester, _FakeKasirRepository(const []));
    expect(find.text('Belum ada riwayat'), findsOneWidget);
  });

  testWidgets('loading jujur', (tester) async {
    await _pump(
      tester,
      _FakeKasirRepository(
        const [],
        streamFactory: () => Stream<List<PlacedOrder>>.empty(),
      ),
      settle: false,
    );
    expect(find.textContaining('Memuat riwayat pesanan kasir'), findsOneWidget);
  });

  testWidgets('error jujur', (tester) async {
    await _pump(
      tester,
      _FakeKasirRepository(
        const [],
        streamFactory: () =>
            Stream<List<PlacedOrder>>.error(const NetworkFailure()),
      ),
    );
    expect(find.text('Riwayat gagal dimuat'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets('detail menampilkan audit status dan pembayaran nyata', (
    tester,
  ) async {
    final order = _order(
      id: 'audit',
      status: 'completed',
      paymentStatus: 'paid',
      paymentMethod: 'qris',
      total: 22000,
      statusHistory: [
        OrderStatusChange(
          id: 'h1',
          toStatus: 'confirmed',
          createdAt: DateTime(2026, 12, 16, 22, 5),
        ),
        OrderStatusChange(
          id: 'h2',
          fromStatus: 'delivering',
          toStatus: 'completed',
          createdAt: DateTime(2026, 12, 16, 22, 18),
        ),
      ],
      payments: [
        PaymentAttempt(
          id: 'p1',
          method: 'qris',
          status: 'paid',
          amount: 22000,
          confirmedAt: DateTime(2026, 12, 16, 22, 7),
          createdAt: DateTime(2026, 12, 16, 22, 7),
        ),
      ],
    );
    await _pumpDetail(tester, _FakeKasirRepository([order]), 'audit');

    expect(find.text('Catatan Waktu'), findsOneWidget);
    expect(find.text('Pesanan dikonfirmasi'), findsOneWidget);
    expect(find.text('16 Des 2026, 22.05'), findsOneWidget);
    expect(find.text('16 Des 2026, 22.18'), findsOneWidget);
    expect(
      find.text('Pembayaran QRIS dikonfirmasi • Rp 22.000'),
      findsOneWidget,
    );
    expect(find.text('16 Des 2026, 22.07'), findsOneWidget);
    expect(find.textContaining('Uang diterima'), findsNothing);
    expect(find.textContaining('Kembalian'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Pesanan dikonfirmasi')).dy,
      lessThan(
        tester
            .getTopLeft(find.text('Pembayaran QRIS dikonfirmasi • Rp 22.000'))
            .dy,
      ),
    );
    expect(
      tester
          .getTopLeft(find.text('Pembayaran QRIS dikonfirmasi • Rp 22.000'))
          .dy,
      lessThan(tester.getTopLeft(find.text('Pesanan selesai')).dy),
    );
  });

  testWidgets('audit tunai menampilkan uang diterima dan kembalian', (
    tester,
  ) async {
    final order = _order(
      id: 'audit-tunai',
      status: 'completed',
      paymentStatus: 'paid',
      total: 14000,
      payments: [
        PaymentAttempt(
          id: 'p-awal',
          method: 'cash',
          status: 'unpaid',
          amount: 14000,
          createdAt: DateTime(2026, 12, 20, 2, 28),
        ),
        PaymentAttempt(
          id: 'p-lunas',
          method: 'cash',
          status: 'paid',
          amount: 14000,
          confirmedAt: DateTime(2026, 12, 20, 2, 31),
          createdAt: DateTime(2026, 12, 20, 2, 31),
          cashTendered: 20000,
          cashChange: 6000,
        ),
      ],
    );
    await _pumpDetail(tester, _FakeKasirRepository([order]), 'audit-tunai');

    expect(
      find.text('Pembayaran Tunai dikonfirmasi • Rp 14.000'),
      findsOneWidget,
    );
    expect(
      find.text('Uang diterima Rp 20.000 • Kembalian Rp 6.000'),
      findsOneWidget,
    );
  });

  testWidgets('audit tunai lama tanpa nominal tidak mengarang kembalian', (
    tester,
  ) async {
    final order = _order(
      id: 'audit-tunai-lama',
      status: 'completed',
      paymentStatus: 'paid',
      total: 14000,
      payments: [
        PaymentAttempt(
          id: 'p-lama',
          method: 'cash',
          status: 'paid',
          amount: 14000,
          confirmedAt: DateTime(2026, 12, 13, 15, 9),
          createdAt: DateTime(2026, 12, 13, 15, 9),
        ),
      ],
    );
    await _pumpDetail(
      tester,
      _FakeKasirRepository([order]),
      'audit-tunai-lama',
    );

    expect(
      find.text('Pembayaran Tunai dikonfirmasi • Rp 14.000'),
      findsOneWidget,
    );
    expect(find.textContaining('Uang diterima'), findsNothing);
    expect(find.textContaining('Kembalian'), findsNothing);
  });

  testWidgets('selesai belum lunas tetap bisa dibayar di outlet', (
    tester,
  ) async {
    final repository = _FakeKasirRepository([
      _order(id: 'belum', status: 'completed', paymentStatus: 'unpaid'),
    ]);
    await _pumpDetail(tester, repository, 'belum');

    expect(find.textContaining('belum lunas'), findsOneWidget);
    expect(find.text('Bayar di Outlet'), findsOneWidget);
  });

  testWidgets('batal belum dibayar tidak menyuruh konfirmasi bayar', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      _FakeKasirRepository([
        _order(id: 'batal', status: 'cancelled', paymentStatus: 'unpaid'),
      ]),
      'batal',
    );

    expect(
      find.text('Pesanan dibatalkan dan belum ada pembayaran yang diterima.'),
      findsOneWidget,
    );
    expect(find.text('Bayar di Outlet'), findsNothing);
  });

  testWidgets('320 dp + text scale 2.0 tanpa overflow', (tester) async {
    await _pump(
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
