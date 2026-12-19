import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../orders/domain/entities/placed_order.dart';
import '../../data/repositories/supabase_kasir_repository.dart';
import '../../domain/entities/kasir_pickup_payment.dart';
import '../../domain/repositories/kasir_repository.dart';
import '../models/kasir_dashboard_data.dart';

final kasirRepositoryProvider = Provider<KasirRepository>(
  (ref) => SupabaseKasirRepository(),
);

final kasirDashboardProvider = StreamProvider.autoDispose<KasirDashboardData>((
  ref,
) {
  final repository = ref.watch(kasirRepositoryProvider);
  return repository.watchOrders().map(KasirDashboardData.fromOrders);
});

final kasirOrderDetailProvider = Provider.autoDispose
    .family<AsyncValue<PlacedOrder?>, String>((ref, orderId) {
      return ref.watch(kasirDashboardProvider).whenData((data) {
        // Data yang dibuat manual tanpa allOrders tetap bisa dibuka dari todayOrders.
        for (final order in data.allOrders) {
          if (order.id == orderId) return order;
        }
        for (final order in data.todayOrders) {
          if (order.id == orderId) return order;
        }
        return null;
      });
    });

class KasirOrderActions {
  KasirOrderActions(this._repository);

  final KasirRepository _repository;

  Future<void> confirmPayment(String orderId) =>
      _repository.confirmPayment(orderId);

  Future<void> confirmPickupPayment(
    String orderId, {
    required KasirPickupPaymentMethod method,
    int? cashTendered,
  }) => _repository.confirmPickupPayment(
    orderId,
    method: method,
    cashTendered: cashTendered,
  );

  Future<void> updateOrderStatus(String orderId, String status) =>
      _repository.updateOrderStatus(orderId, status);
}

final kasirOrderActionsProvider = Provider<KasirOrderActions>(
  (ref) => KasirOrderActions(ref.watch(kasirRepositoryProvider)),
);
