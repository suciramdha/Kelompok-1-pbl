/// Satu baris `order_status_history`.
class OrderStatusChange {
  const OrderStatusChange({
    required this.id,
    required this.toStatus,
    required this.createdAt,
    this.fromStatus,
    this.changedBy,
  });

  final String id;

  /// Null hanya pada baris awal (status pertama pesanan).
  final String? fromStatus;
  final String toStatus;

  /// Null berarti perubahan dari dashboard/service role.
  final String? changedBy;
  final DateTime createdAt;
}
