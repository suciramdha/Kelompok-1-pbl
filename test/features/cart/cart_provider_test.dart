import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokuak/features/cart/presentation/models/cart_line_item.dart';
import 'package:lokuak/features/cart/presentation/providers/cart_provider.dart';

void main() {
  test('cart kosong secara default', () {
    final container = ProviderContainer.test();

    final cart = container.read(cartProvider);
    expect(cart.isEmpty, isTrue);
    expect(cart.itemCount, 0);
    expect(cart.lineCount, 0);
    expect(cart.subtotal, 0);
    expect(cart.total, 0);
    expect(cart.fulfillment, FulfillmentMode.none);
  });

  test('cart menambah item dan total', () {
    final container = ProviderContainer.test();

    container
        .read(cartProvider.notifier)
        .addItem(
          const CartLineItem(
            id: 'test-item',
            menuId: 'teh-es-jumbo',
            name: 'Es Teh Test',
            imageSeed: 'teh-es-jumbo',
            unitPrice: 12000,
            optionLines: [
              CartItemOptionLine(label: 'Suhu', values: ['Dingin']),
            ],
          ),
        );

    expect(container.read(cartProvider).itemCount, 1);
    expect(container.read(cartProvider).total, 14000);

    final notifier = container.read(cartProvider.notifier);
    notifier.selectFulfillment(FulfillmentMode.delivery);
    expect(container.read(cartProvider).total, 22000);

    notifier.selectFulfillment(FulfillmentMode.pickup);
    expect(container.read(cartProvider).total, 14000);
  });

  test('cart menambah beberapa porsi sekaligus', () {
    final container = ProviderContainer.test();

    container
        .read(cartProvider.notifier)
        .addItem(
          const CartLineItem(
            id: 'test-porsi',
            menuId: 'seblak-prasmanan-komplit',
            name: 'Porsi Test',
            imageSeed: 'seblak-prasmanan',
            unitPrice: 16000,
            quantity: 2,
            isCustomize: true,
          ),
        );

    expect(container.read(cartProvider).itemCount, 2);
    expect(container.read(cartProvider).total, 34000);
  });

  test('ongkir hanya ditambahkan saat delivery dipilih', () {
    final container = ProviderContainer.test();
    final notifier = container.read(cartProvider.notifier);

    notifier.addItem(
      const CartLineItem(
        id: 'fulfillment-item',
        menuId: 'nasi-goreng-spesial',
        name: 'Nasi Goreng',
        imageSeed: 'nasi-goreng-spesial',
        unitPrice: 10000,
      ),
    );

    expect(container.read(cartProvider).appliedDeliveryFee, 0);
    expect(container.read(cartProvider).total, 12000);

    notifier.selectFulfillment(FulfillmentMode.delivery);
    expect(container.read(cartProvider).appliedDeliveryFee, 8000);
    expect(container.read(cartProvider).total, 20000);

    notifier.selectFulfillment(FulfillmentMode.pickup);
    expect(container.read(cartProvider).appliedDeliveryFee, 0);
    expect(container.read(cartProvider).total, 12000);
  });

  test('item dengan pilihan berbeda tidak digabung', () {
    final container = ProviderContainer.test();
    final notifier = container.read(cartProvider.notifier);

    notifier.addItem(
      const CartLineItem(
        id: 'level-1',
        menuId: 'mie-rawit-hijau',
        name: 'Mie Rawit Hijau',
        imageSeed: 'mie-rawit-hijau',
        unitPrice: 12000,
        canEdit: true,
        optionLines: [
          CartItemOptionLine(
            label: 'Tingkat Kepedasan',
            values: ['Level 1 - Pedas Santai'],
          ),
        ],
      ),
    );
    notifier.addItem(
      const CartLineItem(
        id: 'level-2',
        menuId: 'mie-rawit-hijau',
        name: 'Mie Rawit Hijau',
        imageSeed: 'mie-rawit-hijau',
        unitPrice: 12000,
        canEdit: true,
        optionLines: [
          CartItemOptionLine(
            label: 'Tingkat Kepedasan',
            values: ['Level 2 - Pedas Nampol'],
          ),
        ],
      ),
    );

    expect(container.read(cartProvider).lineCount, 2);
  });

  test('updateItem mengganti pilihan item yang sama', () {
    final container = ProviderContainer.test();
    final notifier = container.read(cartProvider.notifier);

    notifier.addItem(
      const CartLineItem(
        id: 'edit-item',
        menuId: 'mie-rawit-hijau',
        name: 'Mie Rawit Hijau',
        imageSeed: 'mie-rawit-hijau',
        unitPrice: 12000,
        canEdit: true,
        optionLines: [
          CartItemOptionLine(
            label: 'Tingkat Kepedasan',
            values: ['Level 1 - Pedas Santai'],
          ),
        ],
      ),
    );
    notifier.updateItem(
      const CartLineItem(
        id: 'edit-item',
        menuId: 'mie-rawit-hijau',
        name: 'Mie Rawit Hijau',
        imageSeed: 'mie-rawit-hijau',
        unitPrice: 20000,
        quantity: 2,
        canEdit: true,
        optionLines: [
          CartItemOptionLine(
            label: 'Tingkat Kepedasan',
            values: ['Level 3 - Pedas Narako'],
          ),
          CartItemOptionLine(
            label: 'Topping',
            values: [
              'Telur Mata Sapi / Dadar Ekstra',
              'Bakso Sapi Goreng Crispy',
            ],
          ),
        ],
      ),
    );

    final cart = container.read(cartProvider);
    expect(cart.lineCount, 1);
    expect(cart.items.single.quantity, 2);
    expect(cart.items.single.optionLines.length, 2);
    expect(cart.subtotal, 40000);
  });
}
