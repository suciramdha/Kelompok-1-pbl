import 'order_address_snapshot.dart';
import 'order_status_change.dart';
import 'payment_attempt.dart';
import 'placed_order_item.dart';

/// Snapshot satu pesanan dari DB; nominal adalah nilai server saat checkout.
class PlacedOrder {
  const PlacedOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.fulfillment,
    required this.subtotal,
    required this.deliveryFee,
    required this.serviceFee,
    required this.total,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.customerName,
    this.customerPhone,
    this.items = const <PlacedOrderItem>[],
    this.address,
    this.payments = const <PaymentAttempt>[],
    this.statusHistory = const <OrderStatusChange>[],
  });

  /// UUID baris `orders`.
  final String id;
  final String orderNumber;

  /// `confirmed`, `cooking`, `delivering`, `completed`, atau `cancelled`.
  final String status;

  /// `unpaid`, `waiting_confirmation`, `paid`, atau `refunded`.
  final String paymentStatus;

  /// `qris` atau `cash`.
  final String paymentMethod;

  /// `pickup` atau `delivery`.
  final String fulfillment;

  final String? note;

  /// Nama profil pelanggan untuk tampilan staf; null pada query pelanggan.
  final String? customerName;

  /// Nomor HP profil pelanggan untuk tampilan staf; null pada query pelanggan.
  final String? customerPhone;
  final int subtotal;
  final int deliveryFee;
  final int serviceFee;
  final int total;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<PlacedOrderItem> items;
  final OrderAddressSnapshot? address;
  final List<PaymentAttempt> payments;
  final List<OrderStatusChange> statusHistory;

  bool get isPaid => paymentStatus == 'paid';

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
}
