import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../domain/entities/checkout_order_result.dart';
import '../../domain/entities/order_item_selection.dart';
import '../../domain/entities/placed_order.dart';
import '../../domain/repositories/order_repository.dart';
import '../models/order_dto.dart';

typedef OrderRpcCaller = Future<dynamic> Function(
  String function,
  Map<String, dynamic> params,
);

class SupabaseOrderRepository implements OrderRepository {
  SupabaseOrderRepository({this._rpcCaller, this._currentUserId});

  final OrderRpcCaller? _rpcCaller;
  final String? Function()? _currentUserId;

  static const _orderColumns =
      'id, order_number, status, payment_status, payment_method, '
      'fulfillment, note, subtotal, delivery_fee, service_fee, total, '
      'created_at, updated_at';

  static const _itemColumns =
      'id, menu_id, name_snapshot, unit_price_snapshot, quantity, note, '
      'is_customize, line_total, created_at, menus(slug, image_url), '
      'order_item_options(id, group_label_snapshot, option_label_snapshot, '
      'price_delta_snapshot, quantity)';

  static const _detailColumns =
      '$_orderColumns, order_items($_itemColumns), '
      'order_addresses(recipient_name, phone, address_line, detail, note, '
      'latitude, longitude), '
      'payments(id, method, status, amount, confirmed_by, confirmed_at, '
      'created_at), '
      'order_status_history(id, from_status, to_status, changed_by, '
      'created_at)';

  static const _listColumns = '$_orderColumns, order_items($_itemColumns)';

  @override
  Future<CheckoutOrderResult> createOrder({
    required List<OrderItemSelection> items,
    required String fulfillment,
    required String paymentMethod,
    required String clientRequestId,
    String? addressId,
    String? note,
  }) {
    return _guard(() async {
      _requireUserId();
      if (items.isEmpty) throw const ValidationFailed();
      if (fulfillment != 'pickup' && fulfillment != 'delivery') {
        throw const ValidationFailed();
      }
      if (paymentMethod != 'qris' && paymentMethod != 'cash') {
        throw const ValidationFailed();
      }
      if (clientRequestId.trim().isEmpty) {
        throw const ValidationFailed();
      }

      final params = <String, dynamic>{
        'p_items': [
          for (final item in items)
            {
              'menu_id': item.menuId,
              'quantity': item.quantity,
              'note': _nullIfEmpty(item.note),
              'options': [
                for (final option in item.options)
                  {'option_id': option.optionId, 'quantity': option.quantity},
              ],
            },
        ],
        'p_fulfillment': fulfillment,
        'p_payment_method': paymentMethod,
        'p_address_id': addressId,
        'p_note': _nullIfEmpty(note),
      };

      try {
        final result = await _rpc('create_order', {
          ...params,
          'p_client_request_id': clientRequestId,
        });
        return CheckoutOrderResult(
          orderNumber: _orderNumber(result),
          idempotencyApplied: true,
        );
      } on PostgrestException catch (error) {
        // Kompatibilitas sebelum migrasi idempotency diterapkan: hanya
        // error yang membuktikan signature RPC baru belum ada yang boleh
        // jatuh ke RPC lama. Error bisnis/jaringan tidak pernah diulang
        // diam-diam karena request pertama mungkin sudah sampai server.
        if (!_isMissingIdempotentCreateOrder(error)) rethrow;
        final result = await _rpc('create_order', params);
        return CheckoutOrderResult(
          orderNumber: _orderNumber(result),
          idempotencyApplied: false,
        );
      }
    });
  }

  Future<dynamic> _rpc(String function, Map<String, dynamic> params) {
    final caller = _rpcCaller;
    if (caller != null) return caller(function, params);
    return supabaseClient.rpc(function, params: params);
  }

  String _orderNumber(dynamic result) {
    if (result is! String || result.trim().isEmpty) {
      throw const UnknownFailure();
    }
    return result;
  }

  bool _isMissingIdempotentCreateOrder(PostgrestException error) {
    final message = error.message.toLowerCase();
    final details = error.details?.toString().toLowerCase() ?? '';
    final hint = error.hint?.toString().toLowerCase() ?? '';
    final text = '$message $details $hint';
    final mentionsNewSignature =
        text.contains('p_client_request_id') ||
        (text.contains('create_order') &&
            (text.contains('could not find') ||
                text.contains('does not exist') ||
                text.contains('schema cache')));
    return mentionsNewSignature &&
        (error.code == 'PGRST202' ||
            error.code == '42883' ||
            text.contains('could not find') ||
            text.contains('does not exist'));
  }

  @override
  Future<List<PlacedOrder>> listOrders() {
    return _guard(() async {
      final userId = _requireUserId();
      final rows = await supabaseClient
          .from('orders')
          .select(_listColumns)
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .order('created_at', ascending: true, referencedTable: 'order_items');
      return [for (final row in rows) PlacedOrderDto(row).toEntity()];
    });
  }

  @override
  Future<PlacedOrder> getOrderDetail(String orderId) {
    return _guard(() async {
      _requireUserId();
      final row = await supabaseClient
          .from('orders')
          .select(_detailColumns)
          .eq('id', orderId)
          .maybeSingle();
      if (row == null) throw const NotFound();
      return PlacedOrderDto(row).toEntity();
    });
  }

  @override
  Future<void> cancelOrder(String orderId) {
    return _guard(() async {
      _requireUserId();
      await supabaseClient.rpc('cancel_order', params: {'p_order_id': orderId});
    });
  }

  @override
  Future<void> markPaymentClaimed(String orderId) {
    return _guard(() async {
      _requireUserId();
      await supabaseClient.rpc(
        'mark_payment_claimed',
        params: {'p_order_id': orderId},
      );
    });
  }

  @override
  Stream<PlacedOrder> watchOrder(String orderId) async* {
    yield await getOrderDetail(orderId);

    final controller = StreamController<PlacedOrder>();
    Future<void> refetch() async {
      if (controller.isClosed) return;
      try {
        controller.add(await getOrderDetail(orderId));
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    final channel = supabaseClient
        .channel('order-watch-$orderId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: orderId,
          ),
          callback: (_) => unawaited(refetch()),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'order_status_history',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'order_id',
            value: orderId,
          ),
          callback: (_) => unawaited(refetch()),
        );
    channel.subscribe((status, error) {
      if (error != null || status == RealtimeSubscribeStatus.channelError) {
        if (!controller.isClosed) controller.addError(const NetworkFailure());
      }
    });

    try {
      yield* controller.stream;
    } finally {
      await controller.close();
      await supabaseClient.removeChannel(channel);
    }
  }

  String _requireUserId() {
    final userId =
        _currentUserId?.call() ?? supabaseClient.auth.currentUser?.id;
    if (userId == null) throw const AuthRequired();
    return userId;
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
    } on AuthException {
      throw const AuthRequired();
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const NetworkFailure();
    }
  }

  AppFailure _mapPostgrestException(PostgrestException error) {
    final message = error.message;
    final checkout = checkoutFailureForServerMessage(message);
    if (checkout != null) return checkout;
    if (error.code == '42501' || message == 'permission_denied') {
      return const PermissionDenied();
    }
    if (message == 'order_not_found' || error.code == 'PGRST116') {
      return const NotFound();
    }
    if (error.code == '23503' ||
        error.code == '23514' ||
        error.code == 'P0001' ||
        _validationMessages.contains(message)) {
      return const ValidationFailed();
    }
    return const UnknownFailure();
  }

  static const _validationMessages = <String>{
    'payment_not_unpaid',
    'payment_not_confirmable',
    'order_cancelled',
    'order_not_cancellable',
    'delivery_disabled',
    'cart_empty',
    'menu_unavailable',
    'address_not_found',
    'address_required',
    'fulfillment_required',
    'payment_method_required',
    'invalid_quantity',
    'invalid_option',
    'invalid_option_quantity',
    'outlet_not_configured',
    'location_missing',
    'delivery_out_of_range',
    'option_not_available',
    'menu_not_found',
    'invalid_status',
  };
}
