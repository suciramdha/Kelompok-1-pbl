import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/errors/app_failure.dart';

void main() {
  test('semua pesan stabil checkout punya pesan Indonesia, bukan mentah', () {
    const messages = [
      'fulfillment_required',
      'cart_empty',
      'outlet_not_configured',
      'delivery_disabled',
      'address_required',
      'address_not_found',
      'location_missing',
      'delivery_out_of_range',
      'menu_not_found',
      'menu_unavailable',
      'invalid_quantity',
      'invalid_option',
      'option_not_available',
      'invalid_option_quantity',
      'menu_stock_insufficient',
      'topping_stock_insufficient',
      'checkout_idempotency_conflict',
      'client_request_id_required',
    ];

    for (final message in messages) {
      final failure = checkoutFailureForServerMessage(message);
      expect(failure, isA<CheckoutFailed>(), reason: message);
      final copy = (failure! as CheckoutFailed).message;
      expect(copy, isNotEmpty, reason: message);
      expect(copy, isNot(contains(message)), reason: message);
      expect(copy, isNot(contains('_')), reason: message);
    }
  });

  test('pesan kunci menjelaskan jalan keluarnya', () {
    String copyOf(String message) =>
        (checkoutFailureForServerMessage(message)! as CheckoutFailed).message;

    expect(copyOf('delivery_out_of_range'), contains('luar jangkauan'));
    expect(copyOf('delivery_disabled'), contains('pick up'));
    expect(copyOf('address_required'), contains('alamat'));
    expect(copyOf('location_missing'), contains('ongkir'));
    expect(copyOf('menu_stock_insufficient'), contains('Stok menu'));
    expect(copyOf('topping_stock_insufficient'), contains('Stok topping'));
  });

  test(
    'auth_required menjadi AuthRequired dan pesan asing tidak dipetakan',
    () {
      expect(
        checkoutFailureForServerMessage('auth_required'),
        isA<AuthRequired>(),
      );
      expect(checkoutFailureForServerMessage('sesuatu_yang_baru'), isNull);
    },
  );
}
