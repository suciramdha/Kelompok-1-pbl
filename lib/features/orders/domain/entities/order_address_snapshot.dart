/// Snapshot alamat kirim pada `order_addresses`, apa adanya saat checkout.
class OrderAddressSnapshot {
  const OrderAddressSnapshot({
    required this.recipientName,
    required this.addressLine,
    this.phone,
    this.detail,
    this.note,
    this.latitude,
    this.longitude,
  });

  final String recipientName;
  final String? phone;
  final String addressLine;
  final String? detail;
  final String? note;
  final double? latitude;
  final double? longitude;
}
