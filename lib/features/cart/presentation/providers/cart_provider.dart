import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/supabase_cart_repository.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/cart_option.dart';
import '../../domain/entities/cart_snapshot.dart';
import '../../domain/repositories/cart_repository.dart';
import '../../../orders/domain/entities/order_item_selection.dart';
import '../../../orders/presentation/providers/orders_provider.dart';
import '../models/cart_line_item.dart';
import '../models/cart_payment_option.dart';

/// Opsi pengambilan; `none` berarti belum dipilih.
enum FulfillmentMode { none, delivery, pickup }

class CartState {
  const CartState({
    required this.items,
    this.serviceFee = 0,
    this.deliveryFee = 0,
    this.paymentMethodId = cartDefaultPaymentMethodId,
    this.fulfillment = FulfillmentMode.none,
    this.note = '',
    this.outletName = '',
    this.deliveryEnabled = false,
    this.qrisStaticPayload,
  });

  final List<CartLineItem> items;
  final int serviceFee;
  final int deliveryFee;
  final String paymentMethodId;
  final FulfillmentMode fulfillment;
  final String note;
  final String outletName;
  final bool deliveryEnabled;

  /// Payload QRIS statis dari `outlets`; null bila belum diisi owner.
  final String? qrisStaticPayload;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  int get lineCount => items.length;

  int get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  bool get isDelivery => fulfillment == FulfillmentMode.delivery;

  int get appliedDeliveryFee => isDelivery ? deliveryFee : 0;

  int get total => isEmpty ? 0 : subtotal + serviceFee + appliedDeliveryFee;

  bool get isEmpty => items.isEmpty;
}

final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => SupabaseCartRepository(),
);

class CartController extends AsyncNotifier<CartState> {
  CartRepository get _repository => ref.read(cartRepositoryProvider);

  @override
  Future<CartState> build() async {
    final session = ref.watch(sessionProvider);
    if (session == null) return const CartState(items: <CartLineItem>[]);
    return _toState(await ref.watch(cartRepositoryProvider).fetchCart());
  }

  /// Muat ulang isi cart dari server.
  Future<void> refresh() async {
    state = AsyncData(await _repository.fetchCart().then(_toState));
  }

  Future<void> addItem({
    required String menuId,
    required int quantity,
    String? note,
    List<CartOptionSelection> options = const [],
  }) {
    return _apply(
      (repository) => repository.addItem(
        menuId: menuId,
        quantity: quantity,
        note: note,
        options: options,
      ),
    );
  }

  Future<void> updateItem({
    required String cartItemId,
    required String? note,
    int? quantity,
    List<CartOptionSelection> options = const [],
  }) {
    return _apply(
      (repository) => repository.updateItem(
        cartItemId: cartItemId,
        note: note,
        quantity: quantity,
        options: options,
      ),
    );
  }

  Future<void> setQuantity(String cartItemId, int quantity) {
    return _apply(
      (repository) => repository.setItemQuantity(cartItemId, quantity),
    );
  }

  Future<void> setItemNote(String cartItemId, String? note) {
    return _apply((repository) => repository.setItemNote(cartItemId, note));
  }

  Future<void> removeItem(String cartItemId) {
    return _apply((repository) => repository.removeItem(cartItemId));
  }

  Future<void> selectPaymentMethod(String id) {
    if (!cartPaymentOptions.any((option) => option.id == id)) {
      return Future.value();
    }
    return _apply((repository) => repository.setPaymentMethod(id));
  }

  Future<void> selectFulfillment(FulfillmentMode mode) {
    if (mode == FulfillmentMode.delivery &&
        !(state.value?.deliveryEnabled ?? false)) {
      return Future.value();
    }
    return _apply(
      (repository) => repository.setFulfillment(switch (mode) {
        FulfillmentMode.none => null,
        FulfillmentMode.delivery => 'delivery',
        FulfillmentMode.pickup => 'pickup',
      }),
    );
  }

  Future<void> setAddress(String? addressId) {
    return _apply((repository) => repository.setAddress(addressId));
  }

  Future<void> setNote(String? note) {
    return _apply((repository) => repository.setNote(note));
  }

  /// Membuat pesanan dari snapshot server terbaru; server mengosongkan cart.
  ///
  /// Pilot pickup-only, jadi metode yang belum dipilih berarti `pickup`.
  /// Mengembalikan `order_number` dari respons RPC.
  Future<String> checkout() async {
    final cartRepository = _repository;
    final snapshot = await cartRepository.fetchCart();
    if (snapshot.items.isEmpty) throw const ValidationFailed();

    final orderNumber = await ref
        .read(orderRepositoryProvider)
        .createOrder(
          items: [
            for (final item in snapshot.items)
              OrderItemSelection(
                menuId: item.menuId,
                quantity: item.quantity,
                note: item.note,
                options: [
                  for (final option in item.options)
                    OrderOptionSelection(
                      optionId: option.optionId,
                      quantity: option.quantity,
                    ),
                ],
              ),
          ],
          fulfillment: snapshot.fulfillment ?? 'pickup',
          paymentMethod: snapshot.paymentMethod ?? cartDefaultPaymentMethodId,
          addressId: snapshot.addressId,
          note: snapshot.note,
        );

    // Order sudah dibuat; gagal refresh cart tidak boleh menggagalkan checkout.
    try {
      state = AsyncData(_toState(await cartRepository.fetchCart()));
    } catch (_) {}
    return orderNumber;
  }

  Future<void> clear() async {
    await _repository.clear();
    if (!ref.mounted) return;
    state = AsyncData(_toState(await _repository.fetchCart()));
  }

  /// Item aktif, dipakai halaman edit untuk mengisi pilihan awal.
  CartLineItem? itemById(String id) {
    for (final item in state.value?.items ?? const <CartLineItem>[]) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> _apply(
    Future<CartSnapshot> Function(CartRepository repository) action,
  ) async {
    final snapshot = await action(_repository);
    if (!ref.mounted) return;
    state = AsyncData(_toState(snapshot));
  }

  CartState _toState(CartSnapshot snapshot) {
    final deliveryEnabled = snapshot.outlet.deliveryEnabled;
    return CartState(
      items: [for (final item in snapshot.items) _toLineItem(item)],
      serviceFee: snapshot.outlet.serviceFee,
      deliveryFee: snapshot.outlet.deliveryFeeFlat,
      paymentMethodId: snapshot.paymentMethod ?? cartDefaultPaymentMethodId,
      fulfillment: switch (snapshot.fulfillment) {
        'pickup' => FulfillmentMode.pickup,
        'delivery' when deliveryEnabled => FulfillmentMode.delivery,
        _ => FulfillmentMode.none,
      },
      note: snapshot.note ?? '',
      outletName: snapshot.outlet.name,
      deliveryEnabled: deliveryEnabled,
      qrisStaticPayload: snapshot.outlet.qrisStaticPayload,
    );
  }

  CartLineItem _toLineItem(CartItem item) {
    final options = item.options;
    return CartLineItem(
      id: item.id,
      menuId: item.menuId,
      name: item.name,
      imageSeed: item.slug,
      unitPrice: item.unitPrice,
      quantity: item.quantity,
      note: item.note,
      spiceLevel: _spiceLevel(options),
      temperature: _firstLabel(options, 'suhu'),
      toppingIds: [
        for (final option in options)
          if (option.groupSlug.startsWith('topping-')) option.optionSlug,
      ],
      kuahId: _firstSlug(options, 'kuah'),
      toppingQuantities: {
        for (final option in options)
          if (option.groupSlug.startsWith('topping-'))
            option.optionSlug: option.quantity,
      },
      optionLines: _optionLines(options),
      canEdit: options.isNotEmpty,
      isCustomize: options.any((option) => option.groupSlug == 'kuah'),
    );
  }

  int? _spiceLevel(List<CartOption> options) {
    for (final option in options) {
      if (!option.optionSlug.startsWith('level-')) continue;
      final level = int.tryParse(option.optionSlug.substring('level-'.length));
      if (level != null) return level;
    }
    return null;
  }

  String? _firstSlug(List<CartOption> options, String groupSlug) {
    for (final option in options) {
      if (option.groupSlug == groupSlug) return option.optionSlug;
    }
    return null;
  }

  String? _firstLabel(List<CartOption> options, String groupSlug) {
    for (final option in options) {
      if (option.groupSlug == groupSlug) return option.optionLabel;
    }
    return null;
  }

  List<CartItemOptionLine> _optionLines(List<CartOption> options) {
    final lines = <CartItemOptionLine>[];
    for (final option in options) {
      final value = option.quantity > 1
          ? '${option.optionLabel} (${option.quantity})'
          : option.optionLabel;
      if (lines.isNotEmpty && lines.last.label == option.groupLabel) {
        final previous = lines.removeLast();
        lines.add(
          CartItemOptionLine(
            label: previous.label,
            values: [...previous.values, value],
          ),
        );
      } else {
        lines.add(
          CartItemOptionLine(label: option.groupLabel, values: [value]),
        );
      }
    }
    return lines;
  }
}

final cartProvider = AsyncNotifierProvider<CartController, CartState>(
  CartController.new,
);
