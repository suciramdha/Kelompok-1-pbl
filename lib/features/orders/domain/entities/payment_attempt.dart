/// Satu baris `payments`: percobaan awal atau konfirmasi staf.
class PaymentAttempt {
  const PaymentAttempt({
    required this.id,
    required this.method,
    required this.status,
    required this.amount,
    required this.createdAt,
    this.confirmedBy,
    this.confirmedAt,
    this.cashTendered,
    this.cashChange,
  });

  final String id;

  /// `qris` atau `cash`.
  final String method;

  /// `unpaid`, `waiting_confirmation`, `paid`, atau `refunded`.
  final String status;
  final int amount;
  final String? confirmedBy;
  final DateTime? confirmedAt;
  final DateTime createdAt;

  /// Uang tunai yang diterima kasir; null untuk QRIS/data lama.
  final int? cashTendered;

  /// Kembalian tunai yang dihitung server; null untuk QRIS/data lama.
  final int? cashChange;
}
