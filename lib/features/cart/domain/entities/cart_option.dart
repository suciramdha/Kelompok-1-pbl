/// Satu opsi terpilih pada baris keranjang, dihitung dari master oleh server.
class CartOption {
  const CartOption({
    required this.optionId,
    required this.optionSlug,
    required this.groupSlug,
    required this.groupLabel,
    required this.optionLabel,
    required this.delta,
    required this.quantity,
  });

  final String optionId;
  final String optionSlug;
  final String groupSlug;
  final String groupLabel;
  final String optionLabel;
  final int delta;
  final int quantity;
}

/// Opsi yang dikirim ke repository; harga tidak pernah ikut dikirim.
class CartOptionSelection {
  const CartOptionSelection({required this.optionId, this.quantity = 1});

  final String optionId;
  final int quantity;

  @override
  bool operator ==(Object other) {
    return other is CartOptionSelection &&
        other.optionId == optionId &&
        other.quantity == quantity;
  }

  @override
  int get hashCode => Object.hash(optionId, quantity);
}
