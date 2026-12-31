/// Hasil pembuatan pesanan dari RPC checkout.
class CheckoutOrderResult {
  const CheckoutOrderResult({
    required this.orderNumber,
    required this.idempotencyApplied,
  });

  final String orderNumber;

  /// `false` hanya bila client terpaksa memakai RPC lama yang belum
  /// menerima `client_request_id`, misalnya sebelum migrasi idempotency
  /// diterapkan. Hasil seperti itu tidak boleh diklaim idempoten.
  final bool idempotencyApplied;
}
