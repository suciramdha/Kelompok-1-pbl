import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../../orders/data/models/order_dto.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../../domain/entities/kasir_pickup_payment.dart';
import '../../domain/repositories/kasir_repository.dart';

class SupabaseKasirRepository implements KasirRepository {
  static const _orderColumns =
      'id, order_number, status, payment_status, payment_method, '
      'fulfillment, note, subtotal, delivery_fee, service_fee, total, '
      'created_at, updated_at';

  static const _itemColumns =
      'id, menu_id, name_snapshot, unit_price_snapshot, quantity, note, '
      'is_customize, line_total, created_at, menus(slug, image_url), '
      'order_item_options(id, group_label_snapshot, option_label_snapshot, '
      'price_delta_snapshot, quantity)';

  static const _listColumns =
      '$_orderColumns, order_items($_itemColumns), '
      'order_addresses(recipient_name, phone, address_line, detail, note, '
      'latitude, longitude), '
      'profiles!user_id(full_name, phone), '
      'payments(id, method, status, amount, confirmed_at, created_at, '
      'cash_tendered, cash_change), '
      'order_status_history(id, from_status, to_status, created_at)';

  // Environment yang belum menjalankan migrasi Bayar belum punya kolom
  // tunai; daftar pesanan tetap harus bisa dimuat dari kolom lama.
  static const _legacyListColumns =
      '$_orderColumns, order_items($_itemColumns), '
      'order_addresses(recipient_name, phone, address_line, detail, note, '
      'latitude, longitude), '
      'profiles!user_id(full_name, phone), '
      'payments(id, method, status, amount, confirmed_at, created_at), '
      'order_status_history(id, from_status, to_status, created_at)';

  @override
  Stream<List<PlacedOrder>> watchOrders() async* {
    yield await _fetchOrders();

    final controller = StreamController<List<PlacedOrder>>();
    Future<void> refetch() async {
      if (controller.isClosed) return;
      try {
        controller.add(await _fetchOrders());
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    final channelName =
        'kasir-orders-watch-${DateTime.now().microsecondsSinceEpoch}';
    final channel = supabaseClient
        .channel(channelName)
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'orders',
          callback: (_) => unawaited(refetch()),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'orders',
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

  @override
  Future<void> confirmPayment(String orderId) {
    return _guard(() async {
      _requireUserId();
      await supabaseClient.rpc(
        'confirm_payment',
        params: {'p_order_id': orderId},
      );
    });
  }

  @override
  Future<void> confirmPickupPayment(
    String orderId, {
    required KasirPickupPaymentMethod method,
    int? cashTendered,
  }) {
    return _guard(() async {
      _requireUserId();
      await supabaseClient.rpc(
        'confirm_pickup_payment',
        params: {
          'p_order_id': orderId,
          'p_method': method.serverValue,
          'p_cash_tendered': cashTendered,
        },
      );
    });
  }

  @override
  Future<void> updateOrderStatus(String orderId, String status) {
    return _guard(() async {
      _requireUserId();
      await supabaseClient.rpc(
        'update_order_status',
        params: {'p_order_id': orderId, 'p_status': status},
      );
    });
  }

  Future<List<PlacedOrder>> _fetchOrders() {
    return _guard(() async {
      _requireUserId();
      try {
        return await _fetchOrdersWithColumns(_listColumns);
      } on PostgrestException catch (error) {
        if (!_isMissingCashColumns(error)) rethrow;
        return _fetchOrdersWithColumns(_legacyListColumns);
      }
    });
  }

  Future<List<PlacedOrder>> _fetchOrdersWithColumns(String columns) async {
    final rows = await supabaseClient
        .from('orders')
        .select(columns)
        .order('created_at', ascending: false)
        .order('created_at', ascending: true, referencedTable: 'order_items');
    return [for (final row in rows) PlacedOrderDto(row).toEntity()];
  }

  bool _isMissingCashColumns(PostgrestException error) {
    final text = '${error.code} ${error.message} ${error.details}'
        .toLowerCase();
    return text.contains('cash_tendered') || text.contains('cash_change');
  }

  String _requireUserId() {
    final user = supabaseClient.auth.currentUser;
    if (user == null) throw const AuthRequired();
    return user.id;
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
    if (message == 'auth_required') return const AuthRequired();
    if (error.code == '42501' || message == 'permission_denied') {
      return const PermissionDenied();
    }
    if (message == 'order_not_found' || error.code == 'PGRST116') {
      return const NotFound();
    }
    if (error.code == 'PGRST202' ||
        message.contains('confirm_pickup_payment')) {
      return const BackendUnavailable();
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
    'invalid_status',
    'pickup_only',
    'pickup_payment_requires_counter',
    'pickup_payment_required',
    'invalid_payment_method',
    'cash_tendered_required',
    'cash_tendered_not_allowed',
    'cash_tendered_insufficient',
  };
}
