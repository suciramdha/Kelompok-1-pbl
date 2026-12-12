import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/orders/domain/entities/order_status_change.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order_item.dart';
import 'package:lokuak/features/orders/presentation/models/order_record.dart';
import 'package:lokuak/features/orders/presentation/providers/orders_provider.dart';

import '../../fixtures/orders/orders_mock.dart';
import '../../helpers/fake_order_repository.dart';

PlacedOrder _domainOf(OrderRecord record) {
  return PlacedOrder(
    id: 'uuid-${record.id}',
    orderNumber: record.id,
    status: record.status.name,
    paymentStatus: record.isPaid ? 'paid' : 'unpaid',
    paymentMethod: record.paymentLabel.startsWith('QRIS') ? 'qris' : 'cash',
    fulfillment: record.fulfillment.name,
    note: record.note,
    subtotal: record.subtotal,
    deliveryFee: 0,
    serviceFee: record.fee,
    total: record.total,
    createdAt: record.createdAt,
    updatedAt: record.createdAt,
    items: [
      for (var i = 0; i < record.items.length; i++)
        PlacedOrderItem(
          id: '${record.id}-item-$i',
          menuId: null,
          nameSnapshot: record.items[i].name,
          unitPriceSnapshot: record.items[i].unitPrice,
          quantity: record.items[i].quantity,
          note: record.items[i].note,
          isCustomize: record.items[i].isCustomize,
          lineTotal: record.items[i].lineTotal,
          createdAt: record.createdAt,
          menuSlug: record.items[i].imageSeed,
          options: [
            for (final line in record.items[i].optionLines)
              for (final value in line.values)
                PlacedOrderItemOption(
                  id: '${record.id}-opt-$value',
                  groupLabelSnapshot: line.label,
                  optionLabelSnapshot: value,
                  priceDeltaSnapshot: 0,
                  quantity: 1,
                ),
          ],
        ),
    ],
    statusHistory: [
      OrderStatusChange(
        id: 'hist-${record.id}',
        toStatus: record.status.name,
        changedBy: record.status == OrderStatus.cancelled ? 'fake-user' : null,
        createdAt: record.createdAt,
      ),
    ],
  );
}

ProviderContainer _container(FakeOrderRepository repository) {
  return ProviderContainer.test(
    overrides: [
      orderRepositoryProvider.overrideWithValue(repository),
      sessionProvider.overrideWithValue(
        const AuthSession(id: 'test-user', role: UserRole.user),
      ),
    ],
  );
}

void main() {
  test('repository berisi 2 pesanan aktif dan 3 riwayat', () async {
    final container = _container(
      FakeOrderRepository(seed: [for (final r in ordersMock) _domainOf(r)]),
    );
    addTearDown(container.dispose);

    final orders = await container.read(ordersProvider.future);

    expect(orders, hasLength(5));
    expect(orders.where((order) => order.isActive), hasLength(2));
    expect(orders.where((order) => !order.isActive), hasLength(3));
    expect(container.read(activeOrdersCountProvider), 2);
  });

  test(
    "status 'ready' dipetakan ke OrderStatus.ready dan tetap aktif",
    () async {
      final record = OrderRecord(
        id: 'SLK-20241028-093',
        createdAt: DateTime(2026, 12, 10, 12),
        dateLabel: '10 Des 2026 • 12:00 WIB',
        status: OrderStatus.ready,
        fulfillment: OrderFulfillment.pickup,
        items: const <OrderItem>[],
        total: 20000,
        paymentLabel: 'Tunai / COD',
      );
      final container = _container(
        FakeOrderRepository(seed: [_domainOf(record)]),
      );
      addTearDown(container.dispose);

      final orders = await container.read(ordersProvider.future);

      expect(orders, hasLength(1));
      expect(orders.single.status, OrderStatus.ready);
      expect(orders.single.status.label, 'Siap Diambil');
      expect(orders.single.isActive, isTrue);
      expect(orders.single.canCancel, isFalse);
      expect(container.read(activeOrdersCountProvider), 1);
    },
  );

  test('pesanan 5 menu menampilkan 3 item dan 2 tersembunyi', () async {
    final container = _container(
      FakeOrderRepository(seed: [for (final r in ordersMock) _domainOf(r)]),
    );
    addTearDown(container.dispose);

    final orders = await container.read(ordersProvider.future);
    final order = orders.firstWhere((order) => order.id == 'SLK-20241028-092');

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

  test('cancelOrder hanya berlaku untuk status Dikonfirmasi', () async {
    final repository = FakeOrderRepository(
      seed: [for (final r in ordersMock) _domainOf(r)],
    );
    final container = _container(repository);
    addTearDown(container.dispose);
    await container.read(ordersProvider.future);
    final notifier = container.read(ordersProvider.notifier);

    OrderRecord byId(String id) =>
        container.read(ordersProvider).value!.firstWhere((o) => o.id == id);

    await notifier.cancelOrder(byId('SLK-20241028-091'));
    expect(byId('SLK-20241028-091').status, OrderStatus.cooking);
    expect(repository.cancelCalls, 0);

    await notifier.cancelOrder(byId('SLK-20241028-092'));
    final cancelled = byId('SLK-20241028-092');

    expect(repository.cancelCalls, 1);
    expect(cancelled.status, OrderStatus.cancelled);
    expect(cancelled.cancelReason, 'Dibatalkan oleh pembeli');
    expect(cancelled.paymentLabel, 'Tunai / COD');
    expect(container.read(activeOrdersCountProvider), 1);
  });
}
