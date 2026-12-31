import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/orders/domain/entities/checkout_idempotency.dart';
import 'package:lokuak/features/orders/domain/entities/order_item_selection.dart';

void main() {
  const items = [
    OrderItemSelection(
      menuId: 'menu-a',
      quantity: 2,
      note: 'tidak pedas',
      options: [
        OrderOptionSelection(optionId: 'opt-a'),
        OrderOptionSelection(optionId: 'opt-b', quantity: 2),
      ],
    ),
    OrderItemSelection(menuId: 'menu-b', quantity: 1),
  ];

  String signature({
    List<OrderItemSelection> value = items,
    String fulfillment = 'pickup',
    String paymentMethod = 'cash',
    String? addressId,
    String? note = 'catatan',
    String? phone = '081234567890',
  }) {
    return checkoutRequestSignature(
      items: value,
      fulfillment: fulfillment,
      paymentMethod: paymentMethod,
      addressId: addressId,
      note: note,
      phone: phone,
    );
  }

  test('kunci checkout berbentuk UUID v4 dan tidak berulang', () {
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final first = newCheckoutRequestId();
    final second = newCheckoutRequestId();
    expect(first, matches(pattern));
    expect(second, matches(pattern));
    expect(second, isNot(first));
  });

  test('urutan item dan opsi tidak mengubah signature', () {
    final reordered = [
      items[1],
      const OrderItemSelection(
        menuId: 'menu-a',
        quantity: 2,
        note: ' tidak pedas ',
        options: [
          OrderOptionSelection(optionId: 'opt-b', quantity: 2),
          OrderOptionSelection(optionId: 'opt-a'),
        ],
      ),
    ];
    expect(signature(value: reordered, note: ' catatan '), signature());
  });

  test('isi checkout berubah mengubah signature', () {
    final base = signature();
    expect(
      signature(
        value: const [
          OrderItemSelection(menuId: 'menu-a', quantity: 3),
          OrderItemSelection(menuId: 'menu-b', quantity: 1),
        ],
      ),
      isNot(base),
    );
    expect(signature(paymentMethod: 'qris'), isNot(base));
    expect(
      signature(fulfillment: 'delivery', addressId: 'addr-home'),
      isNot(base),
    );
    expect(
      signature(fulfillment: 'delivery', addressId: 'addr-office'),
      isNot(signature(fulfillment: 'delivery', addressId: 'addr-home')),
    );
    expect(signature(note: 'catatan lain'), isNot(base));
    expect(signature(phone: '089999999999'), isNot(base));
  });

  test('alamat tidak ikut signature pickup', () {
    expect(signature(addressId: 'addr-home'), signature());
  });
}
