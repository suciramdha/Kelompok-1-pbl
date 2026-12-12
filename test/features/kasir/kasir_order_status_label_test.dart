import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/kasir/presentation/widgets/kasir_order_card.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';

PlacedOrder _order(String status) {
  final now = DateTime(2026, 12, 10, 12);
  return PlacedOrder(
    id: 'order-1',
    orderNumber: 'SLK-1',
    status: status,
    paymentStatus: 'paid',
    paymentMethod: 'qris',
    fulfillment: status == 'delivering' ? 'delivery' : 'pickup',
    subtotal: 10000,
    deliveryFee: 0,
    serviceFee: 0,
    total: 10000,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  test("status 'ready' berlabel 'Siap Ambil' di kartu kasir", () {
    expect(kasirOrderStatusLabel(_order('ready')), 'Siap Ambil');
  });

  test("status 'delivering' berlabel 'Diantar', bukan 'Siap Ambil'", () {
    expect(kasirOrderStatusLabel(_order('delivering')), 'Diantar');
  });
}
