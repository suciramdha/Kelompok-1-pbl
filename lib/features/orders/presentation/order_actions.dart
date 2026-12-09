import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../cart/domain/entities/cart_option.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../catalog/domain/entities/menu_detail.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import 'models/order_record.dart';

/// Menyalin item pesanan ke keranjang, dipakai aksi `Pesan Lagi`.
///
/// Pesanan masih mock, jadi opsi dicocokkan lewat label katalog. Item yang
/// sudah tidak ada di katalog dilewati.
void addOrderItemsToCart(WidgetRef ref, OrderRecord order) {
  unawaited(_add(ref, order));
}

Future<void> _add(WidgetRef ref, OrderRecord order) async {
  final cart = ref.read(cartProvider.notifier);
  final repository = ref.read(catalogRepositoryProvider);

  for (final line in order.items) {
    try {
      final detail = await repository.fetchMenuBySlug(line.menuId);
      if (detail == null) continue;
      await cart.addItem(
        menuId: detail.menu.id,
        quantity: line.quantity,
        note: line.note,
        options: _matchOptions(detail, line.optionLines),
      );
    } catch (_) {
      // Best effort: pesanan mock tidak boleh memblokir keranjang.
    }
  }
}

List<CartOptionSelection> _matchOptions(
  MenuDetail detail,
  List<OrderOptionLine> lines,
) {
  final selections = <CartOptionSelection>[];
  for (final line in lines) {
    final groupSlug = _groupSlugForLabel(line.label);
    for (final value in line.values) {
      for (final group in detail.groups) {
        if (groupSlug != null && group.slug != groupSlug) continue;
        for (final option in group.options) {
          if (option.displayName != value && option.name != value) continue;
          selections.add(CartOptionSelection(optionId: option.id));
          break;
        }
      }
    }
  }
  return selections;
}

String? _groupSlugForLabel(String label) {
  return switch (label) {
    'Tingkat Kepedasan' => 'level-pedas',
    'Kuah' => 'kuah',
    'Suhu' => 'suhu',
    _ => null,
  };
}
