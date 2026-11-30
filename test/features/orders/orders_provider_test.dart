import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/orders/presentation/models/order_record.dart';
import 'package:lokuak/features/orders/presentation/providers/orders_provider.dart';

void main() {
  test('mock berisi 2 pesanan aktif dan 3 riwayat', () {
    final container = ProviderContainer.test();

    final orders = container.read(ordersProvider);

    expect(orders, hasLength(5));
    expect(orders.where((order) => order.isActive), hasLength(2));
    expect(orders.where((order) => !order.isActive), hasLength(3));
    expect(container.read(activeOrdersCountProvider), 2);
  });

  test('pesanan 5 menu menampilkan 3 item dan 2 tersembunyi', () {
    final container = ProviderContainer.test();

    final order = container
        .read(ordersProvider)
        .firstWhere((order) => order.id == 'SLK-20241028-092');

    expect(order.items, hasLength(5));
    expect(order.visibleItems, hasLength(3));
    expect(order.hiddenItemCount, 2);
    expect(order.total, 42000);
    expect(
      order.items.map((item) => item.name),
      containsAll([
        'Mie Rawit Hijau',
        'Nuget Goreng',
        'Teh Es',
        'Es Kosong',
        'Teh Telur',
      ]),
    );
  });

  test('cancelOrder hanya berlaku untuk status Dikonfirmasi', () {
    final container = ProviderContainer.test();
    final notifier = container.read(ordersProvider.notifier);

    notifier.cancelOrder('SLK-20241028-091');
    expect(
      container
          .read(ordersProvider)
          .firstWhere((order) => order.id == 'SLK-20241028-091')
          .status,
      OrderStatus.cooking,
    );

    notifier.cancelOrder('SLK-20241028-092');
    final cancelled = container
        .read(ordersProvider)
        .firstWhere((order) => order.id == 'SLK-20241028-092');

    expect(cancelled.status, OrderStatus.cancelled);
    expect(cancelled.cancelReason, 'Dibatalkan oleh pembeli');
    expect(cancelled.paymentLabel, 'Tunai / COD');
    expect(container.read(activeOrdersCountProvider), 1);
  });
}
