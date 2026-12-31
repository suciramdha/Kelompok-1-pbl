import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/orders/domain/entities/order_address_snapshot.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order_item.dart';
import 'package:lokuak/features/owner/presentation/models/owner_report_csv.dart';
import 'package:lokuak/features/owner/presentation/models/owner_stats.dart';

void main() {
  PlacedOrder order() => PlacedOrder(
    id: 'order-1',
    orderNumber: 'SLK-001',
    status: 'completed',
    paymentStatus: 'paid',
    paymentMethod: 'qris',
    fulfillment: 'delivery',
    subtotal: 24000,
    deliveryFee: 8000,
    serviceFee: 2000,
    total: 34000,
    // 09.06.07 UTC = 16.06.07 WIB.
    createdAt: DateTime.utc(2026, 12, 29, 9, 6, 7),
    updatedAt: DateTime.utc(2026, 12, 29, 9, 30),
    customerName: 'Budi; "Bos"\nBaru',
    customerPhone: '081234567890',
    address: const OrderAddressSnapshot(
      recipientName: 'Budi',
      phone: '081234567890',
      addressLine: 'Jl. Rahasia No. 1',
      latitude: -0.9,
      longitude: 100.3,
    ),
    items: [
      PlacedOrderItem(
        id: 'item-1',
        menuId: 'menu-1',
        nameSnapshot: 'Seblak, Spesial',
        unitPriceSnapshot: 12000,
        quantity: 2,
        isCustomize: true,
        lineTotal: 24000,
        createdAt: DateTime.utc(2026, 12, 29, 9, 6),
        options: const [
          PlacedOrderItemOption(
            id: 'option-1',
            groupLabelSnapshot: 'Topping',
            optionLabelSnapshot: 'Ceker',
            priceDeltaSnapshot: 5000,
            quantity: 2,
          ),
          PlacedOrderItemOption(
            id: 'option-2',
            groupLabelSnapshot: 'Level',
            optionLabelSnapshot: 'Level 3',
            priceDeltaSnapshot: 0,
            quantity: 1,
          ),
        ],
      ),
    ],
  );

  test('CSV laporan memakai BOM, titik koma, quoting, WIB, angka murni', () {
    final csv = buildOwnerReportCsv(
      orders: [order()],
      period: OwnerReportPeriod.today,
      now: DateTime.utc(2026, 12, 29, 10),
    );
    final text = utf8.decode(csv.bytes);

    expect(csv.fileName, 'laporan-lokuak-2026-12-29.csv');
    expect(csv.bytes.take(3), [0xEF, 0xBB, 0xBF]);
    expect(text, startsWith('Tanggal;Jam WIB;Nomor Pesanan;'));
    expect(text, contains('2026-12-29;16:06:07;SLK-001;'));
    expect(text, contains('"Budi; ""Bos""\nBaru"'));
    expect(
      text,
      contains(';Delivery;QRIS;Lunas;Selesai;24000;8000;2000;34000;'),
    );
    expect(text, contains('Seblak, Spesial x2 (Ceker x2, Level 3)'));
    expect(text, isNot(contains('Rp')));
    expect(text, isNot(contains('24.000')));
  });

  test('CSV laporan tidak memuat data pribadi pelanggan', () {
    final text = utf8.decode(
      buildOwnerReportCsv(
        orders: [order()],
        period: OwnerReportPeriod.last7Days,
        now: DateTime.utc(2026, 12, 29, 10),
      ).bytes,
    );

    expect(text, isNot(contains('081234567890')));
    expect(text, isNot(contains('Jl. Rahasia')));
    expect(text, isNot(contains('-0.9')));
    expect(text, isNot(contains('100.3')));
  });

  test('nama file rentang periode jelas', () {
    expect(
      ownerReportCsvFileName(
        period: OwnerReportPeriod.last30Days,
        now: DateTime.utc(2026, 12, 29, 10),
      ),
      'laporan-lokuak-2026-11-30-sampai-2026-12-29.csv',
    );
  });
}
