import '../../../orders/domain/entities/placed_order.dart';

/// Akses kasir ke seluruh pesanan lewat Supabase; widget tidak memanggil Supabase langsung.
abstract class KasirRepository {
  /// Seluruh pesanan terbaru dulu, live saat baris `orders` berubah.
  Stream<List<PlacedOrder>> watchOrders();

  /// Menandai pembayaran terkonfirmasi lewat RPC `confirm_payment`.
  Future<void> confirmPayment(String orderId);

  /// Mengubah status pesanan lewat RPC `update_order_status`.
  Future<void> updateOrderStatus(String orderId, String status);
}
