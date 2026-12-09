import 'cart_option.dart';

/// Baris keranjang hasil view `cart_lines`; harga sudah dihitung server.
class CartItem {
  const CartItem({
    required this.id,
    required this.menuId,
    required this.slug,
    required this.name,
    required this.imageUrl,
    required this.quantity,
    required this.note,
    required this.isAvailable,
    required this.options,
    required this.unitPrice,
    required this.lineTotal,
  });

  /// `cart_items.id`.
  final String id;
  final String menuId;
  final String slug;
  final String name;
  final String? imageUrl;
  final int quantity;
  final String? note;
  final bool isAvailable;
  final List<CartOption> options;

  /// Harga satuan termasuk seluruh delta opsi.
  final int unitPrice;
  final int lineTotal;
}
