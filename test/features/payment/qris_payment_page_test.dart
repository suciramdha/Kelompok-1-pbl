import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/qris/qris_generator.dart';
import 'package:lokuak/core/utils/rupiah.dart';
import 'package:lokuak/features/cart/presentation/providers/cart_provider.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/presentation/providers/orders_provider.dart';
import 'package:lokuak/features/payment/presentation/pages/qris_payment_page.dart';
import 'package:lokuak/features/payment/presentation/providers/qris_provider.dart';

import '../../fixtures/cart/cart_fixture.dart';
import '../../helpers/fake_order_repository.dart';

const _pngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA'
    'hKmMIQAAAABJRU5ErkJggg==';

final Uint8List _pngBytes = base64Decode(_pngBase64);

QrisResult qrisResult(int amountRupiah) {
  return QrisResult(
    payload: 'payload-qris',
    pngBytes: _pngBytes,
    amountRupiah: amountRupiah,
    amountLabel: formatRupiah(amountRupiah),
  );
}

final _orderFixture = PlacedOrder(
  id: 'uuid-order-1',
  orderNumber: 'SLK-TEST-001',
  status: 'confirmed',
  paymentStatus: 'unpaid',
  paymentMethod: 'qris',
  fulfillment: 'pickup',
  subtotal: 20000,
  deliveryFee: 0,
  serviceFee: 2000,
  total: 22000,
  createdAt: DateTime(2026, 12, 9, 6),
  updatedAt: DateTime(2026, 12, 9, 6),
);

/// Keranjang berisi satu item; total = 20.000 + biaya layanan 2.000.
class _SeededCartController extends CartController {
  @override
  Future<CartState> build() async => cartStateFixture;
}

class _FakeQrisGenerator implements QrisGenerator {
  _FakeQrisGenerator({this.error});

  final QrisException? error;
  int calls = 0;

  @override
  Future<QrisResult> generate({
    required String staticPayload,
    required int amountRupiah,
  }) async {
    calls += 1;
    final failure = error;
    if (failure != null) throw failure;
    return qrisResult(amountRupiah);
  }
}

/// Generator yang menahan hasil sampai test menyelesaikannya.
class _ControlledQrisGenerator implements QrisGenerator {
  final Completer<QrisResult> _completer = Completer<QrisResult>();

  @override
  Future<QrisResult> generate({
    required String staticPayload,
    required int amountRupiah,
  }) {
    return _completer.future;
  }

  void complete(QrisResult result) => _completer.complete(result);
}

Future<void> pumpQrisPage(
  WidgetTester tester, {
  required QrisGenerator generator,
  FakeOrderRepository? orderRepository,
  bool orderDetailPending = false,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cartProvider.overrideWith(_SeededCartController.new),
        qrisGeneratorProvider.overrideWithValue(generator),
        orderRepositoryProvider.overrideWithValue(
          orderRepository ?? FakeOrderRepository(seed: [_orderFixture]),
        ),
        if (orderDetailPending)
          placedOrderDetailProvider('SLK-TEST-001')
              .overrideWith((ref) => const Stream<PlacedOrder>.empty()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: const QrisPaymentPage(orderNumber: 'SLK-TEST-001'),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('loading lalu menampilkan QR dan nominal', (tester) async {
    final generator = _ControlledQrisGenerator();

    await pumpQrisPage(tester, generator: generator);

    expect(find.text('Menyiapkan kode QRIS...'), findsOneWidget);
    expect(find.text('Rp 22.000'), findsOneWidget);

    generator.complete(qrisResult(22000));
    await tester.pumpAndSettle();

    expect(find.text('Menyiapkan kode QRIS...'), findsNothing);
    expect(find.text('Total Pembayaran'), findsOneWidget);
    expect(find.text('Nominal sudah terisi otomatis'), findsOneWidget);
    expect(find.text('Rp 22.000'), findsWidgets);
    expect(find.text('Lokuak Lesehan'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Saya Sudah Bayar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('total belum termuat tidak tampil sebagai Rp0', (tester) async {
    await pumpQrisPage(
      tester,
      generator: _FakeQrisGenerator(),
      orderDetailPending: true,
    );

    expect(find.textContaining('Rp 0'), findsNothing);
    expect(find.text('Memuat…'), findsOneWidget);
    expect(find.text('Menyiapkan kode QRIS...'), findsOneWidget);
  });

  testWidgets('error menampilkan pesan dan Coba Lagi memuat ulang', (
    tester,
  ) async {
    final generator = _FakeQrisGenerator(
      error: const QrisException(
        QrisFailure.network,
        'Tidak ada koneksi internet',
      ),
    );

    await pumpQrisPage(tester, generator: generator);
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada koneksi'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.text('Saya Sudah Bayar'), findsNothing);
    expect(generator.calls, 1);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(generator.calls, 2);
    expect(find.text('Tidak ada koneksi'), findsOneWidget);
  });

  testWidgets('tap Saya Sudah Bayar menandai menunggu konfirmasi kasir', (
    tester,
  ) async {
    final generator = _FakeQrisGenerator();
    final orderRepository = FakeOrderRepository(seed: [_orderFixture]);

    await pumpQrisPage(
      tester,
      generator: generator,
      orderRepository: orderRepository,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saya Sudah Bayar'));
    await tester.pumpAndSettle();

    expect(orderRepository.claimCalls, 1);
    expect(find.text('Terima kasih!'), findsOneWidget);
    expect(find.textContaining('sudah kamu konfirmasi'), findsOneWidget);
    expect(find.text('Kembali ke Beranda'), findsOneWidget);
    expect(find.text('Saya Sudah Bayar'), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 dp + text scale 2.0 tidak overflow', (tester) async {
    await pumpQrisPage(
      tester,
      generator: _FakeQrisGenerator(),
      size: const Size(320, 844),
      textScale: 2,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(Image), findsOneWidget);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape phone tidak overflow', (tester) async {
    await pumpQrisPage(
      tester,
      generator: _FakeQrisGenerator(),
      size: const Size(844, 390),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Pembayaran'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
