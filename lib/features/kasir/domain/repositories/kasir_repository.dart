import '../../../orders/domain/entities/placed_order.dart';
import '../entities/kasir_pickup_payment.dart';

/// Akses kasir ke seluruh pesanan lewat Supabase; widget tidak memanggil Supabase langsung.
abstract class KasirRepository {
  /// Seluruh pesanan terbaru dulu, live saat baris `orders` berubah.
  Stream<List<PlacedOrder>> watchOrders();

  /// Menandai pembayaran delivery terkonfirmasi lewat RPC `confirm_payment`.
  Future<void> confirmPayment(String orderId);

  /// Mengonfirmasi pembayaran pickup di outlet lewat RPC khusus pickup.
  ///
  /// [cashTendered] wajib untuk tunai dan harus null untuk QRIS statis.
  /// Server tetap menghitung total serta kembalian dari pesanan.
  Future<void> confirmPickupPayment(
    String orderId, {
    required KasirPickupPaymentMethod method,
    int? cashTendered,
  });

  /// Mengubah status pesanan lewat RPC `update_order_status`.
  Future<void> updateOrderStatus(String orderId, String status);
}
