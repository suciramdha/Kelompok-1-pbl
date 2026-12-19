/// Metode akhir yang benar-benar diterima kasir di outlet untuk pickup.
enum KasirPickupPaymentMethod {
  qrisStatic('qris', 'QRIS statis'),
  cash('cash', 'Tunai');

  const KasirPickupPaymentMethod(this.serverValue, this.label);

  final String serverValue;
  final String label;
}
