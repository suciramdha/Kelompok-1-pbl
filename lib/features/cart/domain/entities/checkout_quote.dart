/// Rincian checkout dari RPC `preview_checkout`; semua nominal server.
///
/// Klien tidak menghitung ongkir, ambang gratis, maupun total sendiri.
class CheckoutQuote {
  const CheckoutQuote({
    required this.subtotal,
    required this.deliveryFee,
    required this.serviceFee,
    required this.total,
    this.distanceKm,
  });

  final int subtotal;
  final int deliveryFee;
  final int serviceFee;
  final int total;

  /// Jarak pengantaran dari server; `null` untuk pick up.
  final double? distanceKm;
}
