import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/orders/data/repositories/supabase_order_repository.dart';
import 'package:lokuak/features/orders/domain/entities/order_item_selection.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const items = [OrderItemSelection(menuId: 'menu-a', quantity: 1)];

  test('RPC baru menerima client_request_id dan menandai idempoten', () async {
    final calls = <({String function, Map<String, dynamic> params})>[];
    final repository = SupabaseOrderRepository(
      currentUserId: () => 'user-1',
      rpcCaller: (function, params) async {
        calls.add((function: function, params: params));
        return 'SLK-TEST-001';
      },
    );

    final result = await repository.createOrder(
      items: items,
      fulfillment: 'pickup',
      paymentMethod: 'cash',
      clientRequestId: 'key-1',
    );

    expect(result.orderNumber, 'SLK-TEST-001');
    expect(result.idempotencyApplied, isTrue);
    expect(calls, hasLength(1));
    expect(calls.single.params['p_client_request_id'], 'key-1');
  });

  test(
    'signature RPC baru belum ada jatuh ke RPC lama tanpa klaim idempoten',
    () async {
      final calls = <Map<String, dynamic>>[];
      final repository = SupabaseOrderRepository(
        currentUserId: () => 'user-1',
        rpcCaller: (function, params) async {
          calls.add(params);
          if (params.containsKey('p_client_request_id')) {
            throw const PostgrestException(
              message:
                  'Could not find the function public.create_order'
                  '(p_client_request_id) in the schema cache',
              code: 'PGRST202',
            );
          }
          return 'SLK-TEST-002';
        },
      );

      final result = await repository.createOrder(
        items: items,
        fulfillment: 'pickup',
        paymentMethod: 'cash',
        clientRequestId: 'key-1',
      );

      expect(result.orderNumber, 'SLK-TEST-002');
      expect(result.idempotencyApplied, isFalse);
      expect(calls, hasLength(2));
      expect(calls.first, contains('p_client_request_id'));
      expect(calls.last, isNot(contains('p_client_request_id')));
    },
  );

  test('error bisnis tidak diulang ke RPC lama', () async {
    var calls = 0;
    final repository = SupabaseOrderRepository(
      currentUserId: () => 'user-1',
      rpcCaller: (function, params) async {
        calls += 1;
        throw const PostgrestException(
          message: 'menu_stock_insufficient',
          code: 'P0001',
        );
      },
    );

    await expectLater(
      repository.createOrder(
        items: items,
        fulfillment: 'pickup',
        paymentMethod: 'cash',
        clientRequestId: 'key-1',
      ),
      throwsA(isA<CheckoutFailed>()),
    );
    expect(calls, 1);
  });
}
