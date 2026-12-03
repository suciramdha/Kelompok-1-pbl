// MOCK ONLY — state pesanan sementara.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/orders_mock.dart';
import '../models/order_record.dart';

/// Daftar pesanan in-memory. Tidak ada backend/persistence.
final ordersProvider = NotifierProvider<OrdersNotifier, List<OrderRecord>>(
  OrdersNotifier.new,
);

class OrdersNotifier extends Notifier<List<OrderRecord>> {
  @override
  List<OrderRecord> build() => List.unmodifiable(ordersMock);

  /// Membatalkan pesanan hanya jika masih di tahap `Dikonfirmasi`.
  void cancelOrder(String id) {
    final index = state.indexWhere((order) => order.id == id);
    if (index < 0) return;

    final order = state[index];
    if (!order.canCancel) return;

    final next = [...state];
    next[index] = order.copyWith(
      status: OrderStatus.cancelled,
      cancelReason: 'Dibatalkan oleh pembeli',
      paymentLabel: order.isPaid
          ? '${order.paymentLabel.split(' • ').first} • Dikembalikan'
          : order.paymentLabel,
    );
    state = List.unmodifiable(next);
  }
}

/// Dipakai bottom nav agar badge mengikuti jumlah pesanan aktif.
final activeOrdersCountProvider = Provider<int>((ref) {
  final orders = ref.watch(ordersProvider);
  return orders.where((order) => order.isActive).length;
});

/// Snapshot pesanan untuk halaman Detail Pesanan; null jika ID tidak ada.
final orderByIdProvider = Provider.autoDispose.family<OrderRecord?, String>((
  ref,
  id,
) {
  final orders = ref.watch(ordersProvider);
  for (final order in orders) {
    if (order.id == id) return order;
  }
  return null;
});
