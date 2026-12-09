/// Snapshot satu item pesanan; nama dan harga adalah nilai saat checkout.
class PlacedOrderItem {
  const PlacedOrderItem({
    required this.id,
    required this.menuId,
    required this.nameSnapshot,
    required this.unitPriceSnapshot,
    required this.quantity,
    required this.isCustomize,
    required this.lineTotal,
    required this.createdAt,
    this.note,
    this.menuSlug,
    this.menuImageUrl,
    this.options = const <PlacedOrderItemOption>[],
  });

  final String id;

  /// Null bila menu master sudah dihapus; snapshot tetap ditampilkan.
  final String? menuId;
  final String nameSnapshot;
  final int unitPriceSnapshot;
  final int quantity;
  final String? note;
  final bool isCustomize;
  final int lineTotal;
  final DateTime createdAt;

  /// Dari join `menus`; hanya untuk thumbnail/seed gambar, bukan harga.
  final String? menuSlug;
  final String? menuImageUrl;
  final List<PlacedOrderItemOption> options;
}

class PlacedOrderItemOption {
  const PlacedOrderItemOption({
    required this.id,
    required this.groupLabelSnapshot,
    required this.optionLabelSnapshot,
    required this.priceDeltaSnapshot,
    required this.quantity,
  });

  final String id;
  final String groupLabelSnapshot;
  final String optionLabelSnapshot;
  final int priceDeltaSnapshot;
  final int quantity;
}
