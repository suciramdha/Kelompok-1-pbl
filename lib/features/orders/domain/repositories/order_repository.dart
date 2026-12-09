import '../entities/order_item_selection.dart';
import '../entities/placed_order.dart';

/// Akses pesanan user di Supabase. Widget tidak pernah memanggil Supabase langsung.
///
/// Seluruh nominal berasal dari server lewat RPC `create_order`; client
/// tidak pernah mengirim nominal final.
abstract interface class OrderRepository {
  /// Membuat pesanan dari item keranjang dan mengembalikan `order_number`.
  Future<String> createOrder({
    required List<OrderItemSelection> items,
    required String fulfillment,
    required String paymentMethod,
    String? addressId,
    String? note,
  });

  /// Pesanan milik user, terbaru dulu; item ikut serta, detail tidak.
  Future<List<PlacedOrder>> listOrders();

  /// Satu pesanan milik user beserta item, opsi, alamat, pembayaran, dan history.
  Future<PlacedOrder> getOrderDetail(String orderId);

  Future<void> cancelOrder(String orderId);

  /// `unpaid → waiting_confirmation`; hanya pemilik, lewat RPC.
  Future<void> markPaymentClaimed(String orderId);

  /// Memancarkan detail terbaru setiap `orders`/`order_status_history` berubah.
  Stream<PlacedOrder> watchOrder(String orderId);
}
