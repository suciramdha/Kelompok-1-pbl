import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../orders/domain/entities/placed_order.dart';
import '../../data/repositories/supabase_kasir_repository.dart';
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

// todayOrders adalah daftar terlengkap yang diekspos dashboard; pesanan di
// luar hari ini atau yang batal tidak ada di daftar itu, jadi tampil sebagai
// tidak ditemukan sampai ada query detail khusus.
final kasirOrderDetailProvider = Provider.autoDispose
    .family<AsyncValue<PlacedOrder?>, String>((ref, orderId) {
      return ref.watch(kasirDashboardProvider).whenData((data) {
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

  Future<void> updateOrderStatus(String orderId, String status) =>
      _repository.updateOrderStatus(orderId, status);
}

final kasirOrderActionsProvider = Provider<KasirOrderActions>(
  (ref) => KasirOrderActions(ref.watch(kasirRepositoryProvider)),
);
