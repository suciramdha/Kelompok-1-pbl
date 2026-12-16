import '../entities/cart_option.dart';
import '../entities/cart_snapshot.dart';
import '../entities/checkout_quote.dart';

/// Akses cart user di Supabase. Widget tidak pernah memanggil Supabase langsung.
///
/// Harga satuan dan total baris selalu berasal dari server (`cart_lines`).
abstract interface class CartRepository {
  Future<CartSnapshot> fetchCart();

  /// Menambahkan item; item dengan menu, catatan, dan set opsi yang sama digabung.
  Future<CartSnapshot> addItem({
    required String menuId,
    required int quantity,
    String? note,
    List<CartOptionSelection> options = const [],
  });

  Future<CartSnapshot> updateItem({
    required String cartItemId,
    required String? note,
    int? quantity,
    List<CartOptionSelection> options = const [],
  });

  Future<CartSnapshot> setItemQuantity(String cartItemId, int quantity);

  Future<CartSnapshot> setItemNote(String cartItemId, String? note);

  Future<CartSnapshot> removeItem(String cartItemId);

  Future<CartSnapshot> setFulfillment(String? value);

  Future<CartSnapshot> setPaymentMethod(String? value);

  Future<CartSnapshot> setAddress(String? addressId);

  Future<CartSnapshot> setNote(String? note);

  Future<void> clear();

  /// Quote server untuk keranjang pengguna saat ini.
  ///
  /// Server mengambil keranjang dari sesi sendiri, jadi klien hanya mengirim
  /// cara pengambilan dan alamat terpilih, tidak pernah nominal.
  Future<CheckoutQuote> previewCheckout({
    required String fulfillment,
    String? addressId,
  });
}
