// MOCK ONLY — state keranjang sementara.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/cart_mock.dart';
import '../models/cart_line_item.dart';

/// Opsi pengambilan; default belum dipilih.
enum FulfillmentMode { none, delivery, pickup }

class CartState {
  const CartState({
    required this.items,
    this.deliveryFee = cartDeliveryFee,
    this.serviceFee = cartServiceFee,
    this.distanceLabel = cartDistanceLabel,
    this.paymentMethodId = cartDefaultPaymentMethodId,
    this.fulfillment = FulfillmentMode.none,
  });

  final List<CartLineItem> items;
  final int deliveryFee;
  final int serviceFee;
  final String distanceLabel;
  final String paymentMethodId;
  final FulfillmentMode fulfillment;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  int get lineCount => items.length;

  int get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  bool get isDelivery => fulfillment == FulfillmentMode.delivery;

  int get appliedDeliveryFee => isDelivery ? deliveryFee : 0;

  int get total => isEmpty ? 0 : subtotal + serviceFee + appliedDeliveryFee;

  bool get isEmpty => items.isEmpty;

  CartState copyWith({
    List<CartLineItem>? items,
    String? paymentMethodId,
    FulfillmentMode? fulfillment,
  }) {
    return CartState(
      items: items ?? this.items,
      deliveryFee: deliveryFee,
      serviceFee: serviceFee,
      distanceLabel: distanceLabel,
      paymentMethodId: paymentMethodId ?? this.paymentMethodId,
      fulfillment: fulfillment ?? this.fulfillment,
    );
  }
}

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() => const CartState(items: <CartLineItem>[]);

  void addItem(CartLineItem item) {
    final index = state.items.indexWhere(
      (existing) => existing.signature == item.signature,
    );
    if (index < 0) {
      final quantity = item.quantity.clamp(1, 20);
      final normalized = quantity == item.quantity
          ? item
          : item.copyWith(quantity: quantity);
      state = state.copyWith(
        items: List.unmodifiable([...state.items, normalized]),
      );
      return;
    }
    final next = [...state.items];
    next[index] = next[index].copyWith(
      quantity: (next[index].quantity + item.quantity).clamp(1, 20),
    );
    state = state.copyWith(items: List.unmodifiable(next));
  }

  void setQuantity(String id, int quantity) {
    final index = state.items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final next = [...state.items];
    next[index] = next[index].copyWith(quantity: quantity.clamp(1, 20));
    state = state.copyWith(items: List.unmodifiable(next));
  }

  void incrementItem(String id) {
    final item = _itemById(id);
    if (item == null) return;
    setQuantity(id, item.quantity + 1);
  }

  void decrementItem(String id) {
    final item = _itemById(id);
    if (item == null) return;
    setQuantity(id, item.quantity - 1);
  }

  /// Mengganti item dengan `id` yang sama, mis. setelah mengedit pilihan.
  void updateItem(CartLineItem item) {
    final index = state.items.indexWhere((existing) => existing.id == item.id);
    if (index < 0) return;
    final next = [...state.items];
    next[index] = item;
    state = state.copyWith(items: List.unmodifiable(next));
  }

  void removeItem(String id) {
    final next = state.items.where((item) => item.id != id).toList();
    state = state.copyWith(items: List.unmodifiable(next));
  }

  void selectPaymentMethod(String id) {
    if (!cartPaymentOptions.any((option) => option.id == id)) return;
    state = state.copyWith(paymentMethodId: id);
  }

  void selectFulfillment(FulfillmentMode mode) {
    state = state.copyWith(fulfillment: mode);
  }

  void setItemNote(String id, String value) {
    final index = state.items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final trimmed = value.trim();
    final next = [...state.items];
    next[index] = next[index].withNote(trimmed.isEmpty ? null : trimmed);
    state = state.copyWith(items: List.unmodifiable(next));
  }

  CartLineItem? itemById(String id) => _itemById(id);

  CartLineItem? _itemById(String id) {
    for (final item in state.items) {
      if (item.id == id) return item;
    }
    return null;
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);
