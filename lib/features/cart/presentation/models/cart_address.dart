/// Ringkasan alamat pengantaran untuk kartu keranjang.
class CartAddress {
  const CartAddress({
    required this.label,
    required this.tag,
    required this.address,
    required this.note,
  });

  final String label;
  final String tag;
  final String address;
  final String note;
}
