import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/cart/domain/entities/cart_option.dart';
import 'package:lokuak/features/cart/domain/entities/checkout_quote.dart';
import 'package:lokuak/features/cart/presentation/providers/cart_provider.dart';

import 'package:lokuak/features/orders/presentation/providers/orders_provider.dart';
import 'package:lokuak/features/outlet/domain/entities/outlet_hours.dart';

import '../../helpers/fake_cart_repository.dart';
import '../../helpers/fake_order_repository.dart';

ProviderContainer _container(
  FakeCartRepository repository, {
  FakeOrderRepository? orders,
  List<String>? requestIds,
}) {
  var requestIdIndex = 0;
  final container = ProviderContainer.test(
    overrides: [
      cartRepositoryProvider.overrideWithValue(repository),
      if (orders != null) orderRepositoryProvider.overrideWithValue(orders),
      if (requestIds != null)
        checkoutRequestIdGeneratorProvider.overrideWithValue(
          () => requestIds[requestIdIndex++],
        ),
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

    await notifier.selectFulfillment(
      FulfillmentMode.delivery,
      defaultAddressId: 'addr-home',
    );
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

    await notifier.selectFulfillment(
      FulfillmentMode.delivery,
      defaultAddressId: 'addr-home',
    );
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

  test(
    'alamat utama tertulis ke keranjang dan ganti alamat menulis ulang',
    () async {
      final repository = FakeCartRepository(
        basePrices: {'seblak': 10000},
        deliveryEnabled: true,
        deliveryFees: {'addr-home': 8000, 'addr-office': 12000},
      );
      final orders = FakeOrderRepository();
      final container = _container(repository, orders: orders);
      final notifier = await _load(container);
      await notifier.addItem(menuId: 'seblak', quantity: 1);

      await notifier.selectFulfillment(
        FulfillmentMode.delivery,
        defaultAddressId: 'addr-home',
      );
      var cart = container.read(cartProvider).value!;
      expect(repository.storedAddressId, 'addr-home');
      expect(cart.addressId, 'addr-home');
      expect(cart.quote?.deliveryFee, 8000);
      expect(cart.quote?.total, 20000);
      expect(repository.previewCalls.last, (
        fulfillment: 'delivery',
        addressId: 'addr-home',
      ));

      await notifier.setAddress('addr-office');
      cart = container.read(cartProvider).value!;
      expect(repository.setAddressCalls, ['addr-home', 'addr-office']);
      expect(repository.storedAddressId, 'addr-office');
      expect(cart.quote?.deliveryFee, 12000);
      expect(cart.quote?.total, 24000);

      await notifier.checkout();
      expect(orders.lastFulfillment, 'delivery');
      expect(orders.lastAddressId, 'addr-office');
    },
  );

  test('alamat dari carts.address_id dimuat apa adanya', () async {
    final repository = FakeCartRepository(
      basePrices: {'seblak': 10000},
      deliveryEnabled: true,
      deliveryFees: {'addr-office': 12000},
      initialFulfillment: 'delivery',
      initialAddressId: 'addr-office',
    );
    await repository.addItem(menuId: 'seblak', quantity: 1);
    final container = _container(repository);
    await container.read(cartProvider.future);

    final cart = container.read(cartProvider).value!;
    expect(cart.addressId, 'addr-office');
    expect(cart.quote?.total, 24000);
    expect(repository.setAddressCalls, isEmpty);
  });

  test('ongkir gratis dari server tetap quote sah', () async {
    final repository = FakeCartRepository(
      basePrices: {'seblak': 60000},
      deliveryEnabled: true,
      deliveryFees: {'addr-home': 0},
    );
    final container = _container(repository);
    final notifier = await _load(container);
    await notifier.addItem(menuId: 'seblak', quantity: 1);
    await notifier.selectFulfillment(
      FulfillmentMode.delivery,
      defaultAddressId: 'addr-home',
    );

    final cart = container.read(cartProvider).value!;
    expect(cart.quote?.deliveryFee, 0);
    expect(cart.quote?.total, 62000);
    expect(cart.canCheckout, isTrue);
  });

  test(
    'delivery tanpa alamat tidak meminta quote dan tidak bisa checkout',
    () async {
      final repository = FakeCartRepository(
        basePrices: {'seblak': 10000},
        deliveryEnabled: true,
      );
      final container = _container(repository);
      final notifier = await _load(container);
      await notifier.addItem(menuId: 'seblak', quantity: 1);
      final callsBefore = repository.previewCalls.length;

      await notifier.selectFulfillment(FulfillmentMode.delivery);

      final cart = container.read(cartProvider).value!;
      expect(cart.quote, isNull);
      expect(cart.quoteError, isNull);
      expect(cart.canCheckout, isFalse);
      expect(repository.previewCalls, hasLength(callsBefore));
      await expectLater(notifier.checkout(), throwsA(isA<CheckoutFailed>()));
    },
  );

  test(
    'luar radius tampil sebagai error, memblokir, lalu bisa dicoba lagi',
    () async {
      final repository = FakeCartRepository(
        basePrices: {'seblak': 10000},
        deliveryEnabled: true,
      );
      repository.previewErrorsByAddress['addr-home'] =
          checkoutFailureForServerMessage('delivery_out_of_range')!;
      final container = _container(repository);
      final notifier = await _load(container);
      await notifier.addItem(menuId: 'seblak', quantity: 1);
      await notifier.selectFulfillment(
        FulfillmentMode.delivery,
        defaultAddressId: 'addr-home',
      );

      var cart = container.read(cartProvider).value!;
      expect(cart.quote, isNull);
      expect(cart.quoteError, contains('luar jangkauan'));
      expect(cart.canCheckout, isFalse);

      repository.previewErrorsByAddress.clear();
      await notifier.retryQuote();
      cart = container.read(cartProvider).value!;
      expect(cart.quoteError, isNull);
      expect(cart.canCheckout, isTrue);
    },
  );

  test(
    'delivery mati dari server tampil dan delivery nonaktif tidak dipilih',
    () async {
      final disabled = FakeCartRepository(basePrices: {'seblak': 10000});
      final disabledContainer = _container(disabled);
      final disabledNotifier = await _load(disabledContainer);
      await disabledNotifier.addItem(menuId: 'seblak', quantity: 1);
      await disabledNotifier.selectFulfillment(
        FulfillmentMode.delivery,
        defaultAddressId: 'addr-home',
      );
      expect(
        disabledContainer.read(cartProvider).value!.fulfillment,
        FulfillmentMode.none,
      );
      expect(disabled.storedAddressId, isNull);

      final repository = FakeCartRepository(
        basePrices: {'seblak': 10000},
        deliveryEnabled: true,
      );
      repository.previewErrorsByAddress['addr-home'] =
          checkoutFailureForServerMessage('delivery_disabled')!;
      final container = _container(repository);
      final notifier = await _load(container);
      await notifier.addItem(menuId: 'seblak', quantity: 1);
      await notifier.selectFulfillment(
        FulfillmentMode.delivery,
        defaultAddressId: 'addr-home',
      );
      final cart = container.read(cartProvider).value!;
      expect(cart.quoteError, contains('Delivery belum tersedia'));
      expect(cart.canCheckout, isFalse);
    },
  );

  test(
    'pick up meminta quote tanpa alamat dan checkout tanpa alamat',
    () async {
      final repository = FakeCartRepository(
        basePrices: {'seblak': 10000},
        deliveryEnabled: true,
      );
      final orders = FakeOrderRepository();
      final container = _container(repository, orders: orders);
      final notifier = await _load(container);
      await notifier.addItem(menuId: 'seblak', quantity: 1);
      await notifier.selectFulfillment(
        FulfillmentMode.delivery,
        defaultAddressId: 'addr-home',
      );
      await notifier.selectFulfillment(FulfillmentMode.pickup);

      final cart = container.read(cartProvider).value!;
      expect(repository.previewCalls.last, (
        fulfillment: 'pickup',
        addressId: null,
      ));
      expect(cart.quote?.deliveryFee, 0);
      expect(cart.quote?.distanceKm, isNull);
      expect(cart.quote?.total, 12000);

      await notifier.checkout();
      expect(orders.lastFulfillment, 'pickup');
      expect(orders.lastAddressId, isNull);
    },
  );

  test('isi keranjang berubah meminta quote lagi', () async {
    final repository = FakeCartRepository(
      basePrices: {'seblak': 10000},
      deliveryEnabled: true,
    );
    final container = _container(repository);
    final notifier = await _load(container);
    await notifier.addItem(menuId: 'seblak', quantity: 1);
    await notifier.selectFulfillment(
      FulfillmentMode.delivery,
      defaultAddressId: 'addr-home',
    );
    final callsBefore = repository.previewCalls.length;
    final id = container.read(cartProvider).value!.items.single.id;

    await notifier.setQuantity(id, 3);

    expect(repository.previewCalls, hasLength(callsBefore + 1));
    expect(container.read(cartProvider).value!.quote?.total, 40000);
  });

  test(
    'quote memuat memblokir checkout dan respons terlambat tidak menimpa',
    () async {
      final repository = FakeCartRepository(
        basePrices: {'seblak': 10000},
        deliveryEnabled: true,
      );
      final container = _container(repository);
      final notifier = await _load(container);
      await notifier.addItem(menuId: 'seblak', quantity: 1);
      await notifier.selectFulfillment(
        FulfillmentMode.delivery,
        defaultAddressId: 'addr-home',
      );

      final slow = Completer<CheckoutQuote>();
      repository.previewOverride = (fulfillment, addressId) {
        if (addressId == 'addr-office') return slow.future;
        return Future.value(
          const CheckoutQuote(
            subtotal: 10000,
            deliveryFee: 8000,
            serviceFee: 2000,
            total: 20000,
            distanceKm: 2,
          ),
        );
      };

      final late = notifier.setAddress('addr-office');
      await pumpEventQueue();
      var cart = container.read(cartProvider).value!;
      expect(cart.quoteLoading, isTrue);
      expect(cart.quote, isNull);
      expect(cart.canCheckout, isFalse);
      await expectLater(notifier.checkout(), throwsA(isA<CheckoutFailed>()));

      await notifier.setAddress('addr-home');
      slow.complete(
        const CheckoutQuote(
          subtotal: 10000,
          deliveryFee: 99999,
          serviceFee: 2000,
          total: 111999,
        ),
      );
      await late;

      cart = container.read(cartProvider).value!;
      expect(cart.addressId, 'addr-home');
      expect(cart.quote?.total, 20000);
      expect(cart.canCheckout, isTrue);
    },
  );

  test('keranjang berubah di luar layar menolak checkout quote lama', () async {
    final repository = FakeCartRepository(basePrices: {'seblak': 10000});
    final orders = FakeOrderRepository();
    final container = _container(repository, orders: orders);
    final notifier = await _load(container);
    await notifier.addItem(menuId: 'seblak', quantity: 1);
    final id = container.read(cartProvider).value!.items.single.id;
    await repository.setItemQuantity(id, 2);

    await expectLater(notifier.checkout(), throwsA(isA<CheckoutFailed>()));
    expect(orders.createCalls, 0);
    expect(container.read(cartProvider).value!.quote?.total, 22000);

    await notifier.checkout();
    expect(orders.createCalls, 1);
  });

  test('outlet tutup memblokir quote dan checkout', () async {
    final repository = FakeCartRepository(
      basePrices: {'seblak': 10000},
      outletStatus: const OutletHours(temporarilyClosed: true)
          .statusAt(DateTime.utc(2026, 12, 29, 5)),
    );
    final orders = FakeOrderRepository();
    final container = _container(repository, orders: orders);
    final notifier = await _load(container);
    await notifier.addItem(menuId: 'seblak', quantity: 1);

    final cart = container.read(cartProvider).value!;
    expect(cart.outletStatus?.isOpen, isFalse);
    expect(cart.quote, isNull);
    expect(cart.quoteError, contains('Warung sedang tutup'));
    expect(cart.canCheckout, isFalse);
    await expectLater(notifier.checkout(), throwsA(isA<CheckoutFailed>()));
    expect(orders.createCalls, 0);
  });

  test('checkout bersamaan di provider bergabung ke satu request', () async {
    final repository = FakeCartRepository(basePrices: {'seblak': 10000});
    final orders = FakeOrderRepository()..createGate = Completer<void>();
    final container = _container(
      repository,
      orders: orders,
      requestIds: ['key-1', 'key-2'],
    );
    final notifier = await _load(container);
    await notifier.addItem(menuId: 'seblak', quantity: 1);

    final first = notifier.checkout(phone: '081234567890');
    final second = notifier.checkout(phone: '081234567890');
    await pumpEventQueue();
    expect(orders.createCalls, 1);
    expect(orders.createClientRequestIds, ['key-1']);

    orders.createGate!.complete();
    expect(await first, await second);
    expect(orders.createCalls, 1);
    expect(notifier.lastCheckoutIdempotencyApplied, isTrue);
  });

  test(
    'respons hilang lalu retry isi sama memakai kunci dan pesanan sama',
    () async {
      final repository = FakeCartRepository(basePrices: {'seblak': 10000});
      final orders = FakeOrderRepository()
        ..nextCreateError = const NetworkFailure()
        ..throwAfterRecording = true;
      final container = _container(
        repository,
        orders: orders,
        requestIds: ['key-1', 'key-2'],
      );
      final notifier = await _load(container);
      await notifier.addItem(menuId: 'seblak', quantity: 1);

      await expectLater(
        notifier.checkout(phone: '081234567890'),
        throwsA(isA<NetworkFailure>()),
      );
      final orderNumber = await notifier.checkout(phone: '081234567890');

      expect(orderNumber, 'SLK-TEST-001');
      expect(orders.createCalls, 2);
      expect(orders.createClientRequestIds, ['key-1', 'key-1']);
      expect(await orders.listOrders(), hasLength(1));
    },
  );

  test('isi berubah sesudah hasil tidak pasti mengganti kunci', () async {
    final repository = FakeCartRepository(basePrices: {'seblak': 10000});
    final orders = FakeOrderRepository()
      ..nextCreateError = const NetworkFailure();
    final container = _container(
      repository,
      orders: orders,
      requestIds: ['key-1', 'key-2'],
    );
    final notifier = await _load(container);
    await notifier.addItem(menuId: 'seblak', quantity: 1);
    await expectLater(
      notifier.checkout(phone: '081234567890'),
      throwsA(isA<NetworkFailure>()),
    );

    final id = container.read(cartProvider).value!.items.single.id;
    await notifier.setQuantity(id, 2);
    await notifier.checkout(phone: '081234567890');

    expect(orders.createClientRequestIds, ['key-1', 'key-2']);
  });

  test('penolakan bisnis membuang kunci untuk percobaan berikutnya', () async {
    final repository = FakeCartRepository(basePrices: {'seblak': 10000});
    final orders = FakeOrderRepository()
      ..nextCreateError = checkoutFailureForServerMessage(
        'menu_stock_insufficient',
      );
    final container = _container(
      repository,
      orders: orders,
      requestIds: ['key-1', 'key-2'],
    );
    final notifier = await _load(container);
    await notifier.addItem(menuId: 'seblak', quantity: 1);

    await expectLater(
      notifier.checkout(phone: '081234567890'),
      throwsA(isA<CheckoutFailed>()),
    );
    await notifier.checkout(phone: '081234567890');

    expect(orders.createClientRequestIds, ['key-1', 'key-2']);
  });

  test(
    'sukses membuang kunci dan hasil RPC lama tidak diklaim idempoten',
    () async {
      final repository = FakeCartRepository(basePrices: {'seblak': 10000});
      final orders = FakeOrderRepository()..idempotencyApplied = false;
      final container = _container(
        repository,
        orders: orders,
        requestIds: ['key-1', 'key-2'],
      );
      final notifier = await _load(container);
      await notifier.addItem(menuId: 'seblak', quantity: 1);

      await notifier.checkout(phone: '081234567890');
      expect(notifier.lastCheckoutIdempotencyApplied, isFalse);
      await notifier.checkout(phone: '081234567890');

      expect(orders.createClientRequestIds, ['key-1', 'key-2']);
    },
  );
}
