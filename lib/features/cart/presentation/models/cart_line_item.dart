/// Satu baris pilihan yang ditampilkan di bawah nama menu keranjang.
///
/// Contoh label: `Tingkat Kepedasan`, `Topping`, `Suhu`, `Kuah`.
class CartItemOptionLine {
  const CartItemOptionLine({required this.label, required this.values});

  final String label;
  final List<String> values;

  /// Nilai digabung dengan `+`, mis. `Ceker + Telur + Bakso`.
  String get valueText => values.join(' + ');
}

class CartLineItem {
  const CartLineItem({
    required this.id,
    required this.menuId,
    required this.name,
    required this.imageSeed,
    required this.unitPrice,
    this.quantity = 1,
    this.note,
    this.spiceLevel,
    this.temperature,
    this.toppingIds = const <String>[],
    this.kuahId,
    this.toppingQuantities = const <String, int>{},
    this.optionLines = const <CartItemOptionLine>[],
    this.canEdit = false,
    this.isCustomize = false,
  });

  final String id;

  /// ID menu sumber, dipakai untuk membuka halaman edit.
  final String menuId;

  final String name;
  final String imageSeed;
  final int unitPrice;
  final int quantity;
  final String? note;

  /// Level pedas terpilih; `null` jika menu tidak punya pilihan pedas.
  final int? spiceLevel;

  /// Suhu terpilih (mis. `Dingin`); hanya Jus Jeruk.
  final String? temperature;

  /// Topping terpilih untuk menu Detail Menu.
  final List<String> toppingIds;

  /// Kuah terpilih untuk Seblak Prasmanan.
  final String? kuahId;

  /// Porsi topping Seblak Prasmanan (ID topping → jumlah porsi).
  final Map<String, int> toppingQuantities;

  /// Ringkasan pilihan yang ditampilkan per baris di bawah nama menu.
  final List<CartItemOptionLine> optionLines;

  /// True jika menu sumber masih punya pilihan yang bisa diubah.
  final bool canEdit;

  /// True jika item berasal dari halaman Kustomisasi Seblak Prasmanan.
  final bool isCustomize;

  int get lineTotal => unitPrice * quantity;

  /// Kunci penggabungan item identik di keranjang.
  String get signature {
    final lines = optionLines
        .map((line) => '${line.label}:${line.valueText}')
        .join(';');
    return '$menuId|$lines|${note ?? ''}|$unitPrice';
  }

  CartLineItem copyWith({int? quantity}) {
    return CartLineItem(
      id: id,
      menuId: menuId,
      name: name,
      imageSeed: imageSeed,
      unitPrice: unitPrice,
      quantity: quantity ?? this.quantity,
      note: note,
      spiceLevel: spiceLevel,
      temperature: temperature,
      toppingIds: toppingIds,
      kuahId: kuahId,
      toppingQuantities: toppingQuantities,
      optionLines: optionLines,
      canEdit: canEdit,
      isCustomize: isCustomize,
    );
  }

  /// Mengubah atau menghapus catatan item; `null` menghapus catatan.
  CartLineItem withNote(String? note) {
    return CartLineItem(
      id: id,
      menuId: menuId,
      name: name,
      imageSeed: imageSeed,
      unitPrice: unitPrice,
      quantity: quantity,
      note: note,
      spiceLevel: spiceLevel,
      temperature: temperature,
      toppingIds: toppingIds,
      kuahId: kuahId,
      toppingQuantities: toppingQuantities,
      optionLines: optionLines,
      canEdit: canEdit,
      isCustomize: isCustomize,
    );
  }
}
