import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/orders/data/models/order_dto.dart';

Map<String, dynamic> _detailRow() {
  return <String, dynamic>{
    'id': 'order-1',
    'order_number': 'SLK-20261209-001',
    'status': 'cooking',
    'payment_status': 'paid',
    'payment_method': 'qris',
    'fulfillment': 'pickup',
    'note': 'tidak pedas',
    // Sengaja tidak sama dengan jumlah item: nominal DB yang dipakai apa adanya.
    'subtotal': 99999,
    'delivery_fee': 0,
    'service_fee': 2000,
    'total': 101999,
    'created_at': '2026-12-09T06:00:00+00:00',
    'updated_at': '2026-12-09T06:30:00+00:00',
    'order_items': [
      <String, dynamic>{
        'id': 'item-2',
        'menu_id': null,
        'name_snapshot': 'Es Teh',
        'unit_price_snapshot': 5000,
        'quantity': 1,
        'note': null,
        'is_customize': false,
        'line_total': 5000,
        'created_at': '2026-12-09T06:00:02+00:00',
        'menus': null,
        'order_item_options': <dynamic>[],
      },
      <String, dynamic>{
        'id': 'item-1',
        'menu_id': 'menu-1',
        'name_snapshot': 'Seblak Mina',
        'unit_price_snapshot': 15000,
        'quantity': 2,
        'note': 'kuah banyak',
        'is_customize': true,
        'line_total': 36000,
        'created_at': '2026-12-09T06:00:01+00:00',
        'menus': <String, dynamic>{
          'slug': 'minas',
          'image_url': 'https://example.invalid/minas.jpg',
        },
        'order_item_options': [
          <String, dynamic>{
            'id': 'opt-1',
            'group_label_snapshot': 'Tingkat Kepedasan',
            'option_label_snapshot': 'Lvl 2',
            'price_delta_snapshot': 0,
            'quantity': 1,
          },
          <String, dynamic>{
            'id': 'opt-2',
            'group_label_snapshot': 'Topping',
            'option_label_snapshot': 'Sosis Bakar',
            'price_delta_snapshot': 3000,
            'quantity': 1,
          },
        ],
      },
    ],
    'order_addresses': <String, dynamic>{
      'recipient_name': 'Budi',
      'phone': '0812',
      'address_line': 'Jl. Merdeka 1',
      'detail': 'Dekat masjid',
      'note': null,
      'latitude': -6.2,
      'longitude': 106.8,
    },
    'payments': [
      <String, dynamic>{
        'id': 'pay-2',
        'method': 'qris',
        'status': 'paid',
        'amount': 101999,
        'confirmed_by': 'kasir-1',
        'confirmed_at': '2026-12-09T06:10:00+00:00',
        'created_at': '2026-12-09T06:10:00+00:00',
      },
      <String, dynamic>{
        'id': 'pay-1',
        'method': 'qris',
        'status': 'unpaid',
        'amount': 101999,
        'confirmed_by': null,
        'confirmed_at': null,
        'created_at': '2026-12-09T06:00:01+00:00',
      },
    ],
    'order_status_history': [
      <String, dynamic>{
        'id': 'hist-2',
        'from_status': 'confirmed',
        'to_status': 'cooking',
        'changed_by': 'kasir-1',
        'created_at': '2026-12-09T06:30:00+00:00',
      },
      <String, dynamic>{
        'id': 'hist-1',
        'from_status': null,
        'to_status': 'confirmed',
        'changed_by': 'order-1-user',
        'created_at': '2026-12-09T06:00:01+00:00',
      },
    ],
  };
}

void main() {
  test('detail dipetakan apa adanya tanpa hitung ulang nominal', () {
    final order = PlacedOrderDto(_detailRow()).toEntity();

    expect(order.id, 'order-1');
    expect(order.orderNumber, 'SLK-20261209-001');
    expect(order.status, 'cooking');
    expect(order.paymentStatus, 'paid');
    expect(order.paymentMethod, 'qris');
    expect(order.isPaid, isTrue);
    expect(order.fulfillment, 'pickup');
    expect(order.subtotal, 99999);
    expect(order.serviceFee, 2000);
    expect(order.total, 101999);
    expect(order.itemCount, 3);

    // Item terurut created_at naik; snapshot menu hilang tetap tampil.
    expect(order.items.map((item) => item.id), ['item-1', 'item-2']);
    final first = order.items.first;
    expect(first.nameSnapshot, 'Seblak Mina');
    expect(first.unitPriceSnapshot, 15000);
    expect(first.lineTotal, 36000);
    expect(first.menuSlug, 'minas');
    expect(first.menuImageUrl, 'https://example.invalid/minas.jpg');
    expect(first.options.map((o) => o.optionLabelSnapshot), [
      'Lvl 2',
      'Sosis Bakar',
    ]);
    expect(first.options.last.priceDeltaSnapshot, 3000);
    final second = order.items.last;
    expect(second.menuId, isNull);
    expect(second.menuSlug, isNull);
    expect(second.nameSnapshot, 'Es Teh');

    expect(order.address?.recipientName, 'Budi');
    expect(order.address?.addressLine, 'Jl. Merdeka 1');
    expect(order.address?.latitude, -6.2);

    // Pembayaran dan history terurut created_at naik.
    expect(order.payments.map((p) => p.id), ['pay-1', 'pay-2']);
    expect(order.payments.last.status, 'paid');
    expect(order.payments.last.confirmedBy, 'kasir-1');
    expect(order.payments.last.amount, 101999);
    expect(order.statusHistory.map((h) => h.toStatus), [
      'confirmed',
      'cooking',
    ]);
    expect(order.statusHistory.first.fromStatus, isNull);
  });

  test('baris daftar tanpa detail memakai default kosong', () {
    final row = _detailRow()
      ..remove('order_addresses')
      ..remove('payments')
      ..remove('order_status_history');
    final order = PlacedOrderDto(row).toEntity();

    expect(order.address, isNull);
    expect(order.payments, isEmpty);
    expect(order.statusHistory, isEmpty);
    expect(order.items, hasLength(2));
  });

  test('profil staf dan snapshot alamat dipetakan untuk kasir', () {
    final row = _detailRow();
    row['profiles'] = <String, dynamic>{
      'full_name': 'Sari',
      'phone': '0813-9999',
    };
    final order = PlacedOrderDto(row).toEntity();

    expect(order.customerName, 'Sari');
    expect(order.customerPhone, '0813-9999');
    expect(order.address?.recipientName, 'Budi');
    expect(order.address?.phone, '0812');
    expect(order.address?.addressLine, 'Jl. Merdeka 1');
    expect(order.address?.detail, 'Dekat masjid');
    expect(order.address?.note, isNull);
    expect(order.address?.latitude, -6.2);
    expect(order.address?.longitude, 106.8);
  });

  test('profil absen atau phone null tetap aman', () {
    expect(PlacedOrderDto(_detailRow()).toEntity().customerPhone, isNull);

    final row = _detailRow();
    row['profiles'] = <String, dynamic>{'full_name': 'Sari', 'phone': null};
    final order = PlacedOrderDto(row).toEntity();

    expect(order.customerName, 'Sari');
    expect(order.customerPhone, isNull);
  });
}
