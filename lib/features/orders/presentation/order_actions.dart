import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../cart/presentation/models/cart_line_item.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import 'models/order_record.dart';

/// Menyalin seluruh item pesanan ke keranjang, dipakai aksi `Pesan Lagi`.
void addOrderItemsToCart(WidgetRef ref, OrderRecord order) {
  final cart = ref.read(cartProvider.notifier);
  for (var index = 0; index < order.items.length; index++) {
    final line = order.items[index];
    cart.addItem(
      CartLineItem(
        id: '${order.id}-${line.menuId}-$index',
        menuId: line.menuId,
        name: line.name,
        imageSeed: line.imageSeed,
        unitPrice: line.unitPrice,
        quantity: line.quantity,
        note: line.note,
        spiceLevel: line.spiceLevel,
        optionLines: line.optionLines
            .map(
              (option) => CartItemOptionLine(
                label: option.label,
                values: option.values,
              ),
            )
            .toList(growable: false),
        isCustomize: line.isCustomize,
      ),
    );
  }
}
