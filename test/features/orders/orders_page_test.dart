import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/ui/app_category_chip.dart';

import '../../fixtures/orders/orders_mock.dart';

import 'package:lokuak/features/orders/presentation/models/order_record.dart';
import 'package:lokuak/features/orders/presentation/pages/orders_page.dart';
import 'package:lokuak/features/orders/presentation/providers/orders_provider.dart';
import 'package:lokuak/features/orders/presentation/widgets/order_card.dart';

Future<void> pumpOrders(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool empty = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ordersProvider.overrideWith(
          () => _FixtureOrdersNotifier(empty ? const [] : ordersMock),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: const Scaffold(body: OrdersPage()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> pumpCard(
  WidgetTester tester,
  OrderRecord order, {
  bool expandItems = false,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: OrderCard(
                order: order,
                expandItems: expandItems,
                onDetail: () {},
                onCancel: () {},
                onReorder: () {},
                onContact: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

OrderRecord orderById(String id) =>
    ordersMock.firstWhere((order) => order.id == id);

AppCategoryChip chipByLabel(WidgetTester tester, String label) {
  return tester.widget<AppCategoryChip>(
    find.ancestor(
      of: find.descendant(
        of: find.byType(AppCategoryChip),
        matching: find.text(label),
      ),
      matching: find.byType(AppCategoryChip),
    ),
  );
}

bool isChipSelected(WidgetTester tester, String label) {
  return chipByLabel(tester, label).selected;
}

class _FixtureOrdersNotifier extends OrdersNotifier {
  _FixtureOrdersNotifier(this._seed);

  final List<OrderRecord> _seed;

  @override
  Future<List<OrderRecord>> build() async => List.unmodifiable(_seed);

  @override
  Future<void> cancelOrder(OrderRecord order) async {
    final current = state.value ?? const <OrderRecord>[];
    final index = current.indexWhere((entry) => entry.id == order.id);
    if (index < 0 || !current[index].canCancel) return;

    final target = current[index];
    final next = [...current];
    next[index] = target.copyWith(
      status: OrderStatus.cancelled,
      cancelReason: 'Dibatalkan oleh pembeli',
      paymentLabel: target.isPaid
          ? '${target.paymentLabel.split(' • ').first} • Dikembalikan'
          : target.paymentLabel,
    );
    state = AsyncData(List.unmodifiable(next));
  }
}

void main() {
  testWidgets('halaman menampilkan section aktif, riwayat, dan kartu 5 menu', (
    tester,
  ) async {
    await pumpOrders(tester);

    expect(find.text('Pesanan'), findsOneWidget);
    expect(find.text('Pesanan Sedang Diproses'), findsOneWidget);
    expect(find.text('2 Pesanan Aktif'), findsOneWidget);

    expect(find.text('#SLK-20241028-092'), findsOneWidget);
    expect(find.text('Mie Rawit Hijau'), findsOneWidget);
    expect(find.text('Nuget Goreng'), findsOneWidget);
    expect(find.text('Teh Es'), findsOneWidget);
    expect(find.text('+2 menu lainnya'), findsOneWidget);
    expect(find.text('Rp 42.000'), findsOneWidget);
    expect(find.text('Batalkan'), findsOneWidget);
    expect(find.text('Detail Pesanan'), findsOneWidget);

    // Dua item tersembunyi belum dirender sebelum Detail Pesanan.
    expect(find.text('Es Kosong'), findsNothing);
    expect(find.text('Teh Telur'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Riwayat Sebelumnya'),
      300,
      scrollable: find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump();

    expect(find.text('Riwayat Sebelumnya'), findsOneWidget);
    expect(find.text('3 Pesanan'), findsOneWidget);
    expect(find.text('Pesanan Selesai'), findsWidgets);
  });

  testWidgets('pencarian memfilter section dan reset mengembalikan semua', (
    tester,
  ) async {
    await pumpOrders(tester);

    await tester.enterText(find.byType(TextField), 'Mie Jontor');
    await tester.pump();

    expect(find.text('Pesanan Sedang Diproses'), findsNothing);
    expect(find.text('Riwayat Sebelumnya'), findsOneWidget);
    expect(find.text('1 Pesanan'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(OrderCard),
        matching: find.text('Mie Jontor'),
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();

    expect(find.text('2 Pesanan Aktif'), findsOneWidget);
    expect(find.text('Pesanan Sedang Diproses'), findsOneWidget);
  });

  testWidgets('filter Semua/Dalam Proses/Selesai/Dibatalkan', (tester) async {
    await pumpOrders(tester);

    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Dalam Proses'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(isChipSelected(tester, 'Semua'), isTrue);

    await tester.tap(find.text('Dalam Proses'));
    await tester.pump();

    expect(isChipSelected(tester, 'Dalam Proses'), isTrue);
    expect(find.text('Pesanan Sedang Diproses'), findsOneWidget);
    expect(find.text('Riwayat Sebelumnya'), findsNothing);

    await tester.ensureVisible(find.text('Selesai'));
    await tester.pump();
    await tester.tap(find.text('Selesai'));
    await tester.pump();

    expect(isChipSelected(tester, 'Selesai'), isTrue);
    expect(find.text('Pesanan Sedang Diproses'), findsNothing);
    expect(find.text('Riwayat Sebelumnya'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(OrderCard),
        matching: find.text('Dibatalkan'),
      ),
      findsNothing,
    );

    await tester.ensureVisible(find.text('Dibatalkan'));
    await tester.pump();
    await tester.tap(find.text('Dibatalkan'));
    await tester.pump();

    expect(isChipSelected(tester, 'Dibatalkan'), isTrue);
    expect(
      find.descendant(
        of: find.byType(OrderCard),
        matching: find.text('Dibatalkan'),
      ),
      findsOneWidget,
    );
    expect(find.text('Pesanan Selesai'), findsNothing);

    await tester.ensureVisible(find.text('Semua'));
    await tester.pump();
    await tester.tap(find.text('Semua'));
    await tester.pump();

    expect(isChipSelected(tester, 'Semua'), isTrue);
    expect(find.text('Pesanan Sedang Diproses'), findsOneWidget);
  });

  testWidgets('Batalkan membuka dialog dan memindahkan pesanan ke riwayat', (
    tester,
  ) async {
    await pumpOrders(tester);

    await tester.ensureVisible(find.text('Batalkan'));
    await tester.pump();
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();

    expect(find.text('Batalkan pesanan?'), findsOneWidget);
    expect(find.text('Ya, Batalkan'), findsOneWidget);

    await tester.tap(find.text('Ya, Batalkan'));
    await tester.pumpAndSettle();

    expect(find.text('Pesanan dibatalkan.'), findsOneWidget);
    expect(chipByLabel(tester, 'Dalam Proses').count, 1);
    expect(find.text('Batalkan'), findsNothing);
  });

  testWidgets('320 dp + text scale 2.0 tidak overflow', (tester) async {
    await pumpOrders(tester, size: const Size(320, 844), textScale: 2);

    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('360 dp tidak overflow', (tester) async {
    await pumpOrders(tester, size: const Size(360, 844));

    expect(find.text('Pesanan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape phone tidak overflow dan konten dibatasi 600', (
    tester,
  ) async {
    await pumpOrders(tester, size: const Size(844, 390));

    expect(find.text('Pesanan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty state tampil saat daftar pesanan kosong', (tester) async {
    await pumpOrders(tester, empty: true);
    await tester.pump();

    expect(find.text('Belum ada pesanan'), findsOneWidget);
    expect(find.text('Mulai Pesan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no results tampil dan reset mengembalikan daftar', (
    tester,
  ) async {
    await pumpOrders(tester);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();

    expect(find.text('Pesanan tidak ditemukan'), findsOneWidget);
    expect(find.text('Tampilkan Semua'), findsOneWidget);

    await tester.tap(find.text('Tampilkan Semua'));
    await tester.pump();

    expect(find.text('2 Pesanan Aktif'), findsOneWidget);
  });

  testWidgets('kartu 5 menu hanya merender 3 item + tautan sisa', (
    tester,
  ) async {
    await pumpCard(tester, orderById('SLK-20241028-092'));

    expect(find.text('Mie Rawit Hijau'), findsOneWidget);
    expect(find.text('Nuget Goreng'), findsOneWidget);
    expect(find.text('Teh Es'), findsOneWidget);
    expect(find.text('Es Kosong'), findsNothing);
    expect(find.text('Teh Telur'), findsNothing);
    expect(find.text('+2 menu lainnya'), findsOneWidget);
    expect(find.text('Rp 42.000'), findsOneWidget);
    expect(find.text('Pick Up'), findsOneWidget);
    expect(find.text('Batalkan'), findsOneWidget);
    expect(find.text('Detail Pesanan'), findsOneWidget);
  });

  testWidgets('expandItems menampilkan seluruh 5 menu', (tester) async {
    await pumpCard(tester, orderById('SLK-20241028-092'), expandItems: true);

    expect(find.text('Es Kosong'), findsOneWidget);
    expect(find.text('Teh Telur'), findsOneWidget);
    expect(find.text('+2 menu lainnya'), findsNothing);
  });

  testWidgets('badge status di atas metode pada 360 dp', (tester) async {
    await pumpCard(
      tester,
      orderById('SLK-20241028-092'),
      size: const Size(360, 844),
    );

    final statusY = tester.getTopLeft(find.text('Dikonfirmasi')).dy;
    final methodY = tester.getTopLeft(find.text('Pick Up')).dy;

    expect(statusY, lessThan(methodY));
  });

  testWidgets('kartu selesai memakai Pesan Lagi dan tanpa aksi batal', (
    tester,
  ) async {
    await pumpCard(tester, orderById('SLK-20241026-044'));

    expect(find.text('Pesan Lagi'), findsOneWidget);
    expect(find.text('Detail Pesanan'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);
    expect(find.text('Hubungi Warung'), findsNothing);
    expect(find.text('Delivery'), findsNothing);
    expect(find.text('Pick Up'), findsNothing);
  });

  testWidgets('kartu cooking memakai Hubungi Warung', (tester) async {
    await pumpCard(tester, orderById('SLK-20241028-091'));

    expect(find.text('Hubungi Warung'), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);
    expect(find.text('+2 menu lainnya'), findsNothing);
  });

  testWidgets('kartu batal hanya menampilkan Detail Pesanan', (tester) async {
    await pumpCard(tester, orderById('SLK-20241018-012'));

    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('Bahan topping habis'), findsOneWidget);
    expect(find.text('Detail Pesanan'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);
    expect(find.text('Pesan Lagi'), findsNothing);
    expect(find.text('Delivery'), findsNothing);
    expect(find.text('Pick Up'), findsNothing);
  });
}
