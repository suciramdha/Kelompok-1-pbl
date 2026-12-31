import '../entities/checkout_order_result.dart';
import '../entities/order_item_selection.dart';
import '../entities/placed_order.dart';

/// Akses pesanan user di Supabase. Widget tidak pernah memanggil Supabase langsung.
///
/// Seluruh nominal berasal dari server lewat RPC `create_order`; client
/// tidak pernah mengirim nominal final.
abstract interface class OrderRepository {
  /// Membuat pesanan dari item keranjang.
  ///
  /// [clientRequestId] mewakili satu niat checkout. Retry dengan kunci dan
  /// isi yang sama harus mengembalikan pesanan lama, bukan membuat pesanan
  /// baru. Hasil menandai apakah server benar-benar menerapkan
  /// idempotency atau client memakai RPC lama sebelum migrasi.
  Future<CheckoutOrderResult> createOrder({
    required List<OrderItemSelection> items,
    required String fulfillment,
    required String paymentMethod,
    required String clientRequestId,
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
