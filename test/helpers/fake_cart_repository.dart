// MOCK ONLY — repository palsu untuk test; bukan sumber data aplikasi.
import 'dart:math';

import 'package:lokuak/features/cart/domain/entities/cart_item.dart';
import 'package:lokuak/features/cart/domain/entities/cart_option.dart';
import 'package:lokuak/features/cart/domain/entities/cart_snapshot.dart';
import 'package:lokuak/features/cart/domain/entities/outlet_info.dart';
import 'package:lokuak/features/cart/domain/repositories/cart_repository.dart';

class _FakeLine {
  _FakeLine({
    required this.id,
    required this.menuId,
    required this.quantity,
    this.note,
    List<CartOptionSelection> options = const [],
  }) : options = [...options];

  final String id;
  final String menuId;
  int quantity;
  String? note;
  final List<CartOptionSelection> options;
}

/// Meniru perilaku `cart_lines` + merge item, tanpa jaringan.
class FakeCartRepository implements CartRepository {
  FakeCartRepository({
    this.basePrices = const {},
    this.optionDeltas = const {},
    this.serviceFee = 2000,
    this.deliveryFee = 8000,
    this.deliveryEnabled = false,
    this.qrisStaticPayload,
  });
  final Map<String, int> basePrices;
  final Map<String, int> optionDeltas;
  final int serviceFee;
  final int deliveryFee;
  final bool deliveryEnabled;
  final String? qrisStaticPayload;

  final List<_FakeLine> _lines = [];
  String? _fulfillment;
  String? _paymentMethod;
  String? _addressId;
  String? _note;
  int _sequence = 0;

  @override
  Future<CartSnapshot> fetchCart() async => _snapshot();

  @override
  Future<CartSnapshot> addItem({
    required String menuId,
    required int quantity,
    String? note,
    List<CartOptionSelection> options = const [],
  }) async {
    final normalizedNote = _nullIfEmpty(note);
    for (final line in _lines) {
      if (line.menuId == menuId &&
          _nullIfEmpty(line.note) == normalizedNote &&
          _sameOptions(line.options, options)) {
        line.quantity = min(20, line.quantity + quantity);
        return _snapshot();
      }
    }
    _lines.add(
      _FakeLine(
        id: 'line-${_sequence++}',
        menuId: menuId,
        quantity: quantity.clamp(1, 20),
        note: normalizedNote,
        options: options,
      ),
    );
    return _snapshot();
  }

  @override
  Future<CartSnapshot> updateItem({
    required String cartItemId,
    required String? note,
    int? quantity,
    List<CartOptionSelection> options = const [],
  }) async {
    final line = _find(cartItemId);
    line.note = _nullIfEmpty(note);
    if (quantity != null) line.quantity = quantity.clamp(1, 20);
    line.options
      ..clear()
      ..addAll(options);
    return _snapshot();
  }

  @override
  Future<CartSnapshot> setItemQuantity(String cartItemId, int quantity) async {
    _find(cartItemId).quantity = quantity.clamp(1, 20);
    return _snapshot();
  }

  @override
  Future<CartSnapshot> setItemNote(String cartItemId, String? note) async {
    _find(cartItemId).note = _nullIfEmpty(note);
    return _snapshot();
  }

  @override
  Future<CartSnapshot> removeItem(String cartItemId) async {
    _lines.removeWhere((line) => line.id == cartItemId);
    return _snapshot();
  }

  @override
  Future<CartSnapshot> setFulfillment(String? value) async {
    _fulfillment = value;
    return _snapshot();
  }

  @override
  Future<CartSnapshot> setPaymentMethod(String? value) async {
    _paymentMethod = value;
    return _snapshot();
  }

  @override
  Future<CartSnapshot> setAddress(String? addressId) async {
    _addressId = addressId;
    return _snapshot();
  }

  @override
  Future<CartSnapshot> setNote(String? note) async {
    _note = _nullIfEmpty(note);
    return _snapshot();
  }

  @override
  Future<void> clear() async {
    _lines.clear();
    _fulfillment = null;
    _paymentMethod = null;
    _addressId = null;
    _note = null;
  }

  _FakeLine _find(String id) {
    return _lines.firstWhere((line) => line.id == id);
  }

  CartSnapshot _snapshot() {
    return CartSnapshot(
      cartId: 'cart-test',
      fulfillment: _fulfillment,
      paymentMethod: _paymentMethod,
      addressId: _addressId,
      note: _note,
      items: [
        for (final line in _lines)
          CartItem(
            id: line.id,
            menuId: line.menuId,
            slug: line.menuId,
            name: line.menuId,
            imageUrl: null,
            quantity: line.quantity,
            note: line.note,
            isAvailable: true,
            options: [
              for (final option in line.options)
                CartOption(
                  optionId: option.optionId,
                  optionSlug: option.optionId,
                  groupSlug: '',
                  groupLabel: 'Opsi',
                  optionLabel: option.optionId,
                  delta: optionDeltas[option.optionId] ?? 0,
                  quantity: option.quantity,
                ),
            ],
            unitPrice: _unitPrice(line),
            lineTotal: _unitPrice(line) * line.quantity,
          ),
      ],
      outlet: OutletInfo(
        name: 'Seblak Lokuak',
        serviceFee: serviceFee,
        deliveryFeeFlat: deliveryFee,
        deliveryEnabled: deliveryEnabled,
        qrisStaticPayload: qrisStaticPayload,
      ),
    );
  }

  int _unitPrice(_FakeLine line) {
    var total = basePrices[line.menuId] ?? 0;
    for (final option in line.options) {
      total += (optionDeltas[option.optionId] ?? 0) * option.quantity;
    }
    return total;
  }

  bool _sameOptions(
    List<CartOptionSelection> left,
    List<CartOptionSelection> right,
  ) {
    if (left.length != right.length) return false;
    for (final option in left) {
      final match = right.where((item) => item.optionId == option.optionId);
      if (match.isEmpty || match.first.quantity != option.quantity) {
        return false;
      }
    }
    return true;
  }

  String? _nullIfEmpty(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
