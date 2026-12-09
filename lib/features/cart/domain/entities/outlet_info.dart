/// Data outlet yang memengaruhi keranjang; tidak ada nilai default di klien.
class OutletInfo {
  const OutletInfo({
    required this.name,
    required this.serviceFee,
    required this.deliveryFeeFlat,
    required this.deliveryEnabled,
    this.qrisStaticPayload,
  });

  final String name;
  final int serviceFee;
  final int deliveryFeeFlat;
  final bool deliveryEnabled;

  /// Payload QRIS statis outlet; null bila owner belum mengisinya.
  final String? qrisStaticPayload;
}
