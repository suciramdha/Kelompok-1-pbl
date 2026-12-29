import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../domain/entities/cart_option.dart';
import '../../domain/entities/cart_snapshot.dart';
import '../../domain/entities/checkout_quote.dart';
import '../../../outlet/data/repositories/supabase_outlet_repository.dart';
import '../../../outlet/domain/entities/outlet_hours.dart';
import '../../domain/repositories/cart_repository.dart';
import '../models/cart_dto.dart';

class SupabaseCartRepository implements CartRepository {
  static const _lineColumns =
      'cart_item_id, menu_id, slug, name, image_url, quantity, note, '
      'is_available, options, unit_price, line_total';

  static const _cartColumns =
      'id, fulfillment, payment_method, address_id, note';

  static const _outletColumns =
      'name, service_fee, delivery_enabled, qris_static_payload, '
      'opening_time, closing_time, temporarily_closed, timezone';

  static const _maxItemQuantity = 20;

  @override
  Future<CartSnapshot> fetchCart() {
    return _guard(() async {
      final userId = _requireUserId();
      final cartId = await _ensureCartId(userId);
      return _fetch(userId, cartId);
    });
  }

  @override
  Future<CartSnapshot> addItem({
    required String menuId,
    required int quantity,
    String? note,
    List<CartOptionSelection> options = const [],
  }) {
    return _guard(() async {
      final userId = _requireUserId();
      final cartId = await _ensureCartId(userId);

      if (quantity <= 0) throw const ValidationFailed();
      final menu = await supabaseClient
          .from('menus')
          .select('id, is_available')
          .eq('id', menuId)
          .maybeSingle();
      if (menu == null) throw const NotFound();
      if (menu['is_available'] != true) throw const ValidationFailed();

      final selections = _normalizeOptions(options);
      await _validateOptions(menuId, selections);

      final normalizedNote = _nullIfEmpty(note);
      final existing = await _findMergeTarget(
        cartId: cartId,
        menuId: menuId,
        note: normalizedNote,
        options: selections,
      );

      if (existing != null) {
        final nextQuantity = ((existing['quantity'] as int) + quantity).clamp(
          1,
          _maxItemQuantity,
        );
        await supabaseClient
            .from('cart_items')
            .update({'quantity': nextQuantity})
            .eq('id', existing['id'] as String);
      } else {
        final created = await supabaseClient
            .from('cart_items')
            .insert({
              'cart_id': cartId,
              'menu_id': menuId,
              'quantity': quantity.clamp(1, _maxItemQuantity),
              'note': normalizedNote,
            })
            .select('id')
            .single();
        final cartItemId = created['id'] as String;
        if (selections.isNotEmpty) {
          await supabaseClient.from('cart_item_options').insert([
            for (final option in selections)
              {
                'cart_item_id': cartItemId,
                'option_id': option.optionId,
                'quantity': option.quantity,
              },
          ]);
        }
      }

      return _fetch(userId, cartId);
    });
  }

  @override
  Future<CartSnapshot> updateItem({
    required String cartItemId,
    required String? note,
    int? quantity,
    List<CartOptionSelection> options = const [],
  }) {
    return _guard(() async {
      final userId = _requireUserId();
      final cartId = await _ensureCartId(userId);
      final row = await supabaseClient
          .from('cart_items')
          .select('id, cart_id, menu_id')
          .eq('id', cartItemId)
          .eq('cart_id', cartId)
          .maybeSingle();
      if (row == null) throw const NotFound();

      final selections = _normalizeOptions(options);
      await _validateOptions(row['menu_id'] as String, selections);

      await supabaseClient
          .from('cart_items')
          .update({
            'note': _nullIfEmpty(note),
            if (quantity != null)
              'quantity': quantity.clamp(1, _maxItemQuantity),
          })
          .eq('id', cartItemId);

      await supabaseClient
          .from('cart_item_options')
          .delete()
          .eq('cart_item_id', cartItemId);
      if (selections.isNotEmpty) {
        await supabaseClient.from('cart_item_options').insert([
          for (final option in selections)
            {
              'cart_item_id': cartItemId,
              'option_id': option.optionId,
              'quantity': option.quantity,
            },
        ]);
      }

      return _fetch(userId, cartId);
    });
  }

  @override
  Future<CartSnapshot> setItemQuantity(String cartItemId, int quantity) {
    return _guard(() async {
      final userId = _requireUserId();
      final cartId = await _ensureCartId(userId);
      await supabaseClient
          .from('cart_items')
          .update({'quantity': quantity.clamp(1, _maxItemQuantity)})
          .eq('id', cartItemId)
          .eq('cart_id', cartId);
      return _fetch(userId, cartId);
    });
  }

  @override
  Future<CartSnapshot> setItemNote(String cartItemId, String? note) {
    return _guard(() async {
      final userId = _requireUserId();
      final cartId = await _ensureCartId(userId);
      await supabaseClient
          .from('cart_items')
          .update({'note': _nullIfEmpty(note)})
          .eq('id', cartItemId)
          .eq('cart_id', cartId);
      return _fetch(userId, cartId);
    });
  }

  @override
  Future<CartSnapshot> removeItem(String cartItemId) {
    return _guard(() async {
      final userId = _requireUserId();
      final cartId = await _ensureCartId(userId);
      await supabaseClient
          .from('cart_items')
          .delete()
          .eq('id', cartItemId)
          .eq('cart_id', cartId);
      return _fetch(userId, cartId);
    });
  }

  @override
  Future<CartSnapshot> setFulfillment(String? value) {
    return _guard(() async {
      if (value != null && value != 'pickup' && value != 'delivery') {
        throw const ValidationFailed();
      }
      if (value == 'delivery') {
        final outlet = await supabaseClient
            .from('outlets')
            .select('delivery_enabled')
            .eq('is_active', true)
            .order('created_at')
            .limit(1)
            .maybeSingle();
        if (outlet == null || outlet['delivery_enabled'] != true) {
          throw const ValidationFailed();
        }
      }
      return _updateCart({'fulfillment': value});
    });
  }

  @override
  Future<CartSnapshot> setPaymentMethod(String? value) {
    return _guard(() async {
      if (value != null && value != 'qris' && value != 'cash') {
        throw const ValidationFailed();
      }
      return _updateCart({'payment_method': value});
    });
  }

  @override
  Future<CartSnapshot> setAddress(String? addressId) {
    return _guard(() => _updateCart({'address_id': addressId}));
  }

  @override
  Future<CartSnapshot> setNote(String? note) {
    return _guard(() => _updateCart({'note': _nullIfEmpty(note)}));
  }

  @override
  Future<void> clear() {
    return _guard(() async {
      final userId = _requireUserId();
      final cartId = await _ensureCartId(userId);
      await supabaseClient.from('cart_items').delete().eq('cart_id', cartId);
      await supabaseClient
          .from('carts')
          .update({
            'fulfillment': null,
            'payment_method': null,
            'address_id': null,
            'note': null,
          })
          .eq('id', cartId);
    });
  }

  @override
  Future<CheckoutQuote> previewCheckout({
    required String fulfillment,
    String? addressId,
  }) {
    return _guard(() async {
      _requireUserId();
      final result = await supabaseClient.rpc(
        'preview_checkout',
        params: {'p_fulfillment': fulfillment, 'p_address_id': addressId},
      );
      // RPC mengembalikan tabel satu baris, jadi PostgREST memberi list.
      if (result is! List || result.length != 1 || result.single is! Map) {
        throw const UnknownFailure();
      }
      return CheckoutQuoteDto((result.single as Map).cast<String, dynamic>())
          .toEntity();
    });
  }

  Future<CartSnapshot> _updateCart(Map<String, dynamic> values) async {
    final userId = _requireUserId();
    final cartId = await _ensureCartId(userId);
    await supabaseClient.from('carts').update(values).eq('id', cartId);
    return _fetch(userId, cartId);
  }

  Future<String> _ensureCartId(String userId) async {
    final existing = await supabaseClient
        .from('carts')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;

    final created = await supabaseClient
        .from('carts')
        .insert({'user_id': userId})
        .select('id')
        .single();
    return created['id'] as String;
  }

  Future<CartSnapshot> _fetch(String userId, String cartId) async {
    final cartRow = await supabaseClient
        .from('carts')
        .select(_cartColumns)
        .eq('id', cartId)
        .eq('user_id', userId)
        .single();
    final lineRows = await supabaseClient
        .from('cart_lines')
        .select('$_lineColumns, created_at')
        .eq('cart_id', cartId)
        .order('created_at');
    final outletRow = await supabaseClient
        .from('outlets')
        .select(_outletColumns)
        .eq('is_active', true)
        .order('created_at')
        .limit(1)
        .maybeSingle();
    if (outletRow == null) throw const NotFound();
    final status = await _fetchOutletStatus();

    final cart = CartRowDto(cartRow);
    return CartSnapshot(
      cartId: cart.id,
      fulfillment: cart.fulfillment,
      paymentMethod: cart.paymentMethod,
      addressId: cart.addressId,
      note: cart.note,
      items: [for (final row in lineRows) CartItemDto(row).toEntity()],
      outlet: OutletDto(outletRow, status: status).toEntity(),
    );
  }

  Future<OutletStatus> _fetchOutletStatus() async {
    final result = await supabaseClient.rpc('outlet_status');
    if (result is! List || result.length != 1 || result.single is! Map) {
      throw const UnknownFailure();
    }
    return outletStatusFromRow((result.single as Map).cast<String, dynamic>());
  }

  Future<Map<String, dynamic>?> _findMergeTarget({
    required String cartId,
    required String menuId,
    required String? note,
    required List<CartOptionSelection> options,
  }) async {
    final rows = await supabaseClient
        .from('cart_items')
        .select(
          'id, menu_id, quantity, note, '
          'cart_item_options(option_id, quantity)',
        )
        .eq('cart_id', cartId)
        .eq('menu_id', menuId);

    for (final row in rows) {
      if (_nullIfEmpty(row['note'] as String?) != note) continue;
      final rawOptions = row['cart_item_options'];
      final existing = <CartOptionSelection>[
        if (rawOptions is List)
          for (final option in rawOptions)
            if (option is Map)
              CartOptionSelection(
                optionId: option['option_id'] as String,
                quantity: option['quantity'] as int? ?? 1,
              ),
      ];
      if (_sameOptions(existing, options)) return row;
    }
    return null;
  }

  List<CartOptionSelection> _normalizeOptions(
    List<CartOptionSelection> options,
  ) {
    final byId = <String, int>{};
    for (final option in options) {
      if (option.quantity <= 0) throw const ValidationFailed();
      if (byId.containsKey(option.optionId)) throw const ValidationFailed();
      byId[option.optionId] = option.quantity;
    }
    return [
      for (final entry in byId.entries)
        CartOptionSelection(optionId: entry.key, quantity: entry.value),
    ];
  }

  Future<void> _validateOptions(
    String menuId,
    List<CartOptionSelection> options,
  ) async {
    if (options.isEmpty) return;
    final rows = await supabaseClient
        .from('menu_options')
        .select('option_id, options!inner(max_qty, is_active)')
        .eq('menu_id', menuId)
        .inFilter('option_id', [for (final option in options) option.optionId]);
    final byId = <String, Map<String, dynamic>>{
      for (final row in rows) row['option_id'] as String: row,
    };

    for (final option in options) {
      final row = byId[option.optionId];
      if (row == null) throw const ValidationFailed();
      final detail = row['options'];
      if (detail is! Map || detail['is_active'] != true) {
        throw const ValidationFailed();
      }
      final maxQty = detail['max_qty'] as int? ?? 1;
      if (option.quantity > maxQty) throw const ValidationFailed();
    }
  }

  bool _sameOptions(
    List<CartOptionSelection> left,
    List<CartOptionSelection> right,
  ) {
    if (left.length != right.length) return false;
    final leftMap = {for (final item in left) item.optionId: item.quantity};
    final rightMap = {for (final item in right) item.optionId: item.quantity};
    if (leftMap.length != rightMap.length) return false;
    for (final entry in leftMap.entries) {
      if (rightMap[entry.key] != entry.value) return false;
    }
    return true;
  }

  String _requireUserId() {
    final user = supabaseClient.auth.currentUser;
    if (user == null) throw const AuthRequired();
    return user.id;
  }

  String? _nullIfEmpty(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(error);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const NetworkFailure();
    }
  }

  AppFailure _mapPostgrestException(PostgrestException error) {
    final checkout = checkoutFailureForServerMessage(error.message);
    if (checkout != null) return checkout;
    return switch (error.code) {
      '42501' => const PermissionDenied(),
      '23503' || '23514' || 'P0001' => const ValidationFailed(),
      'PGRST116' => const NotFound(),
      _ => const UnknownFailure(),
    };
  }
}
