import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/orders/domain/entities/order_address_snapshot.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order_item.dart';
import 'package:lokuak/features/orders/presentation/pages/order_detail_page.dart';
import 'package:lokuak/features/orders/presentation/providers/orders_provider.dart';

import '../../helpers/fake_order_repository.dart';
import '../../helpers/test_fonts.dart';

PlacedOrder _order({
  String fulfillment = 'delivery',
  String status = 'delivering',
  int deliveryFee = 5000,
}) {
  return PlacedOrder(
    id: 'uuid-order',
    orderNumber: 'SLK-TEST-001',
    status: status,
    paymentStatus: 'unpaid',
    paymentMethod: 'cash',
    fulfillment: fulfillment,
    subtotal: 20000,
    deliveryFee: deliveryFee,
    serviceFee: 2000,
    total: 22000 + deliveryFee,
    createdAt: DateTime.utc(2026, 12, 16, 5),
    updatedAt: DateTime.utc(2026, 12, 16, 6),
    address: fulfillment == 'delivery'
        ? const OrderAddressSnapshot(
            recipientName: 'Siti Rahmawati',
            phone: '081298765432',
            addressLine: 'Jl. Sukajadi Indah RT 02/06, Kota Bandung',
            detail: 'Pagar hitam',
            note: 'Titip di pos satpam',
          )
        : null,
    items: [
      PlacedOrderItem(
        id: 'item-1',
        menuId: 'menu-1',
        nameSnapshot: 'Seblak Lokuak',
        unitPriceSnapshot: 20000,
        quantity: 1,
        isCustomize: false,
        lineTotal: 20000,
        createdAt: DateTime.utc(2026, 12, 16, 5),
        menuSlug: 'seblak-lokuak',
      ),
    ],
  );
}

Future<void> _pump(WidgetTester tester, PlacedOrder order) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        orderRepositoryProvider.overrideWithValue(
          FakeOrderRepository(seed: [order]),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: OrderDetailPage(orderId: order.orderNumber),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('delivery menampilkan snapshot alamat dan biaya terpisah', (
    tester,
  ) async {
    await _pump(tester, _order());

    expect(find.text('Diantar ke'), findsOneWidget);
    expect(find.text('Siti Rahmawati'), findsOneWidget);
    expect(find.text('081298765432'), findsOneWidget);
    expect(
      find.text('Jl. Sukajadi Indah RT 02/06, Kota Bandung'),
      findsOneWidget,
    );
    expect(find.text('Patokan: Pagar hitam'), findsOneWidget);
    expect(find.text('Catatan alamat: Titip di pos satpam'), findsOneWidget);
    expect(find.text('Ongkos Kirim'), findsOneWidget);
    expect(find.text('Rp 5.000'), findsOneWidget);
    expect(find.text('Biaya Layanan & Kemasan'), findsOneWidget);
    expect(find.text('Rp 2.000'), findsOneWidget);
    expect(find.text('Ongkir & Biaya Layanan'), findsNothing);
    expect(find.text('Rp 27.000'), findsOneWidget);
  });

  testWidgets('ongkir gratis dan pick up tidak dicampur', (tester) async {
    await _pump(tester, _order(deliveryFee: 0));
    expect(find.text('Gratis'), findsOneWidget);
    expect(find.text('Rp 2.000'), findsOneWidget);

    await _pump(
      tester,
      _order(fulfillment: 'pickup', status: 'ready', deliveryFee: 0),
    );
    expect(find.text('Diantar ke'), findsNothing);
    expect(find.text('Ongkos Kirim'), findsNothing);
    expect(find.text('Biaya Layanan & Kemasan'), findsOneWidget);
  });
}
