import 'cart_item.dart';
import 'outlet_info.dart';

/// Isi keranjang satu user beserta outlet aktif.
class CartSnapshot {
  const CartSnapshot({
    required this.cartId,
    required this.fulfillment,
    required this.paymentMethod,
    required this.addressId,
    required this.note,
    required this.items,
    required this.outlet,
  });

  final String cartId;

  /// `pickup`, `delivery`, atau `null` bila belum dipilih.
  final String? fulfillment;

  /// `qris`, `cash`, atau `null`.
  final String? paymentMethod;
  final String? addressId;
  final String? note;
  final List<CartItem> items;
  final OutletInfo outlet;

  bool get isEmpty => items.isEmpty;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  int get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);
}
