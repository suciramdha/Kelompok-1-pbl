import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/cart/domain/entities/cart_option.dart';
import 'package:lokuak/features/cart/presentation/providers/cart_provider.dart';

import '../../helpers/fake_cart_repository.dart';

ProviderContainer _container(FakeCartRepository repository) {
  final container = ProviderContainer.test(
    overrides: [
      cartRepositoryProvider.overrideWithValue(repository),
      sessionProvider.overrideWithValue(
        const AuthSession(id: 'test-user', role: UserRole.user),
      ),
    ],
  );
  return container;
}

Future<CartController> _load(ProviderContainer container) async {
  await container.read(cartProvider.future);
  return container.read(cartProvider.notifier);
}

void main() {
  test('cart kosong secara default', () async {
    final container = _container(FakeCartRepository());
    await container.read(cartProvider.future);

    final cart = container.read(cartProvider).value!;
    expect(cart.isEmpty, isTrue);
    expect(cart.itemCount, 0);
    expect(cart.lineCount, 0);
    expect(cart.subtotal, 0);
    expect(cart.total, 0);
    expect(cart.fulfillment, FulfillmentMode.none);
  });

  test('cart menambah item dan total', () async {
    final container = _container(
      FakeCartRepository(
        basePrices: {'teh-es-jumbo': 12000},
        deliveryEnabled: true,
      ),
    );
    final notifier = await _load(container);

    await notifier.addItem(menuId: 'teh-es-jumbo', quantity: 1);

    expect(container.read(cartProvider).value!.itemCount, 1);
    expect(container.read(cartProvider).value!.total, 14000);

    await notifier.selectFulfillment(FulfillmentMode.delivery);
    expect(container.read(cartProvider).value!.total, 22000);

    await notifier.selectFulfillment(FulfillmentMode.pickup);
    expect(container.read(cartProvider).value!.total, 14000);
  });

  test('cart menambah beberapa porsi sekaligus', () async {
    final container = _container(
      FakeCartRepository(basePrices: {'seblak-prasmanan-komplit': 16000}),
    );
    final notifier = await _load(container);

    await notifier.addItem(menuId: 'seblak-prasmanan-komplit', quantity: 2);

    expect(container.read(cartProvider).value!.itemCount, 2);
    expect(container.read(cartProvider).value!.total, 34000);
  });

  test('ongkir hanya ditambahkan saat delivery dipilih', () async {
    final container = _container(
      FakeCartRepository(
        basePrices: {'nasi-goreng-spesial': 10000},
        deliveryEnabled: true,
      ),
    );
    final notifier = await _load(container);

    await notifier.addItem(menuId: 'nasi-goreng-spesial', quantity: 1);

    expect(container.read(cartProvider).value!.appliedDeliveryFee, 0);
    expect(container.read(cartProvider).value!.total, 12000);

    await notifier.selectFulfillment(FulfillmentMode.delivery);
    expect(container.read(cartProvider).value!.appliedDeliveryFee, 8000);
    expect(container.read(cartProvider).value!.total, 20000);

    await notifier.selectFulfillment(FulfillmentMode.pickup);
    expect(container.read(cartProvider).value!.appliedDeliveryFee, 0);
    expect(container.read(cartProvider).value!.total, 12000);
  });

  test('item dengan pilihan berbeda tidak digabung', () async {
    final container = _container(
      FakeCartRepository(
        basePrices: {'mie-rawit-hijau': 12000},
        optionDeltas: {'opt-level-1': 0, 'opt-level-2': 0},
      ),
    );
    final notifier = await _load(container);

    await notifier.addItem(
      menuId: 'mie-rawit-hijau',
      quantity: 1,
      options: const [CartOptionSelection(optionId: 'opt-level-1')],
    );
    await notifier.addItem(
      menuId: 'mie-rawit-hijau',
      quantity: 1,
      options: const [CartOptionSelection(optionId: 'opt-level-2')],
    );

    expect(container.read(cartProvider).value!.lineCount, 2);
  });

  test('item dengan pilihan sama digabung', () async {
    final container = _container(
      FakeCartRepository(
        basePrices: {'mie-rawit-hijau': 12000},
        optionDeltas: {'opt-level-1': 0},
      ),
    );
    final notifier = await _load(container);

    await notifier.addItem(
      menuId: 'mie-rawit-hijau',
      quantity: 1,
      options: const [CartOptionSelection(optionId: 'opt-level-1')],
    );
    await notifier.addItem(
      menuId: 'mie-rawit-hijau',
      quantity: 1,
      options: const [CartOptionSelection(optionId: 'opt-level-1')],
    );

    final cart = container.read(cartProvider).value!;
    expect(cart.lineCount, 1);
    expect(cart.itemCount, 2);
  });

  test('updateItem mengganti pilihan item yang sama', () async {
    final container = _container(
      FakeCartRepository(
        basePrices: {'mie-rawit-hijau': 20000},
        optionDeltas: {'opt-level-3': 0, 'opt-telur-ekstra': 0},
      ),
    );
    final notifier = await _load(container);

    await notifier.addItem(
      menuId: 'mie-rawit-hijau',
      quantity: 1,
      options: const [CartOptionSelection(optionId: 'opt-level-1')],
    );
    final id = container.read(cartProvider).value!.items.single.id;
    await notifier.updateItem(
      cartItemId: id,
      note: null,
      quantity: 2,
      options: const [
        CartOptionSelection(optionId: 'opt-level-3'),
        CartOptionSelection(optionId: 'opt-telur-ekstra'),
      ],
    );

    final cart = container.read(cartProvider).value!;
    expect(cart.lineCount, 1);
    expect(cart.items.single.quantity, 2);
    expect(cart.items.single.optionLines.single.values.length, 2);
    expect(cart.subtotal, 40000);
  });
}
