// MOCK ONLY — repository palsu untuk test; bukan sumber data aplikasi.
import 'dart:async';

import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/orders/domain/entities/checkout_idempotency.dart';
import 'package:lokuak/features/orders/domain/entities/checkout_order_result.dart';
import 'package:lokuak/features/orders/domain/entities/order_item_selection.dart';
import 'package:lokuak/features/orders/domain/entities/order_status_change.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/domain/repositories/order_repository.dart';

class FakeOrderRepository implements OrderRepository {
  FakeOrderRepository({List<PlacedOrder> seed = const <PlacedOrder>[]})
    : _orders = [...seed];

  final List<PlacedOrder> _orders;
  final _controllers = <String, StreamController<PlacedOrder>>{};

  int createCalls = 0;
  int cancelCalls = 0;
  int claimCalls = 0;
  String? lastFulfillment;
  String? lastAddressId;
  String? lastPaymentMethod;
  final List<String> createClientRequestIds = [];
  final Map<String, ({String signature, String orderNumber})>
  _idempotentOrders = {};

  /// Error yang dilempar pada create berikutnya, lalu dibersihkan.
  Object? nextCreateError;

  /// Bila true, pesanan dicatat dulu baru error dilempar: meniru respons
  /// hilang sesudah server sebenarnya membuat pesanan.
  bool throwAfterRecording = false;

  /// Gerbang untuk menahan createOrder saat test guard bersamaan.
  Completer<void>? createGate;

  bool idempotencyApplied = true;

  PlacedOrder _find(String orderId) {
    for (final order in _orders) {
      if (order.id == orderId) return order;
    }
    throw const NotFound();
  }

  void _replace(PlacedOrder order) {
    final index = _orders.indexWhere((entry) => entry.id == order.id);
    _orders[index] = order;
    _controllers[order.id]?.add(order);
  }

  PlacedOrder _copy(
    PlacedOrder order, {
    String? status,
    String? paymentStatus,
    List<OrderStatusChange>? statusHistory,
  }) {
    return PlacedOrder(
      id: order.id,
      orderNumber: order.orderNumber,
      status: status ?? order.status,
      paymentStatus: paymentStatus ?? order.paymentStatus,
      paymentMethod: order.paymentMethod,
      fulfillment: order.fulfillment,
      note: order.note,
      subtotal: order.subtotal,
      deliveryFee: order.deliveryFee,
      serviceFee: order.serviceFee,
      total: order.total,
      createdAt: order.createdAt,
      updatedAt: order.updatedAt,
      items: order.items,
      address: order.address,
      payments: order.payments,
      statusHistory: statusHistory ?? order.statusHistory,
    );
  }

  @override
  Future<CheckoutOrderResult> createOrder({
    required List<OrderItemSelection> items,
    required String fulfillment,
    required String paymentMethod,
    required String clientRequestId,
    String? addressId,
    String? note,
  }) async {
    createCalls += 1;
    createClientRequestIds.add(clientRequestId);
    lastFulfillment = fulfillment;
    lastAddressId = addressId;
    lastPaymentMethod = paymentMethod;
    final gate = createGate;
    if (gate != null) await gate.future;

    final signature = checkoutRequestSignature(
      items: items,
      fulfillment: fulfillment,
      paymentMethod: paymentMethod,
      addressId: addressId,
      note: note,
    );
    final existing = _idempotentOrders[clientRequestId];
    if (existing != null) {
      if (existing.signature != signature) {
        throw const CheckoutFailed(
          'Checkout ini sudah pernah dikirim dengan isi berbeda. Periksa '
          'pesananmu sebelum mencoba lagi.',
        );
      }
      return CheckoutOrderResult(
        orderNumber: existing.orderNumber,
        idempotencyApplied: idempotencyApplied,
      );
    }

    final error = nextCreateError;
    if (error != null && !throwAfterRecording) {
      nextCreateError = null;
      throw error;
    }

    final orderNumber =
        'SLK-TEST-${(_orders.length + 1).toString().padLeft(3, '0')}';
    _idempotentOrders[clientRequestId] = (
      signature: signature,
      orderNumber: orderNumber,
    );
    _orders.insert(
      0,
      PlacedOrder(
        id: 'uuid-created-${_orders.length + 1}',
        orderNumber: orderNumber,
        status: 'confirmed',
        paymentStatus: 'unpaid',
        paymentMethod: paymentMethod,
        fulfillment: fulfillment,
        note: note,
        subtotal: 0,
        deliveryFee: 0,
        serviceFee: 0,
        total: 0,
        createdAt: DateTime(2026, 12, 9),
        updatedAt: DateTime(2026, 12, 9),
      ),
    );
    if (error != null && throwAfterRecording) {
      nextCreateError = null;
      throwAfterRecording = false;
      throw error;
    }
    return CheckoutOrderResult(
      orderNumber: orderNumber,
      idempotencyApplied: idempotencyApplied,
    );
  }

  @override
  Future<List<PlacedOrder>> listOrders() async => [..._orders];

  @override
  Future<PlacedOrder> getOrderDetail(String orderId) async => _find(orderId);

  @override
  Future<void> cancelOrder(String orderId) async {
    cancelCalls += 1;
    final order = _find(orderId);
    if (order.status != 'confirmed') throw const ValidationFailed();
    _replace(
      _copy(
        order,
        status: 'cancelled',
        statusHistory: [
          ...order.statusHistory,
          OrderStatusChange(
            id: 'hist-cancel-$orderId',
            fromStatus: 'confirmed',
            toStatus: 'cancelled',
            changedBy: 'fake-user',
            createdAt: DateTime(2026, 12, 9, 7),
          ),
        ],
      ),
    );
  }

  @override
  Future<void> markPaymentClaimed(String orderId) async {
    claimCalls += 1;
    final order = _find(orderId);
    if (order.paymentStatus != 'unpaid') throw const ValidationFailed();
    _replace(_copy(order, paymentStatus: 'waiting_confirmation'));
  }

  @override
  Stream<PlacedOrder> watchOrder(String orderId) async* {
    yield _find(orderId);
    final controller = _controllers.putIfAbsent(
      orderId,
      StreamController<PlacedOrder>.broadcast,
    );
    yield* controller.stream;
  }
}
