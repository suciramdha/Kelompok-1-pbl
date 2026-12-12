import 'package:flutter_riverpod/flutter_riverpod.dart';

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
