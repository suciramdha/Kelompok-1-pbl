import '../../../outlet/domain/entities/outlet_hours.dart';

/// Data outlet yang memengaruhi keranjang; tidak ada nilai default di klien.
class OutletInfo {
  const OutletInfo({
    required this.name,
    required this.serviceFee,
    required this.deliveryEnabled,
    required this.status,
    this.qrisStaticPayload,
  });

  final String name;
  final int serviceFee;
  final bool deliveryEnabled;

  /// Status buka/tutup dari server saat snapshot keranjang dimuat.
  final OutletStatus status;

  /// Payload QRIS statis outlet; null bila owner belum mengisinya.
  final String? qrisStaticPayload;
}
