import '../../domain/entities/cart_item.dart';
import '../../domain/entities/cart_option.dart';
import '../../domain/entities/checkout_quote.dart';
import '../../../outlet/domain/entities/outlet_hours.dart';
import '../../domain/entities/outlet_info.dart';

class CartItemDto {
  const CartItemDto(this._row);

  final Map<String, dynamic> _row;

  CartItem toEntity() {
    return CartItem(
      id: _row['cart_item_id'] as String,
      menuId: _row['menu_id'] as String,
      slug: _row['slug'] as String,
      name: _row['name'] as String,
      imageUrl: _row['image_url'] as String?,
      quantity: _row['quantity'] as int,
      note: _row['note'] as String?,
      isAvailable: _row['is_available'] as bool? ?? true,
      options: _options(_row['options']),
      unitPrice: _row['unit_price'] as int,
      lineTotal: _row['line_total'] as int,
    );
  }

  List<CartOption> _options(Object? value) {
    if (value is! List) return const [];
    return [
      for (final entry in value)
        if (entry is Map)
          CartOption(
            optionId: entry['option_id'] as String,
            optionSlug: entry['option_slug'] as String? ?? '',
            groupSlug: entry['group_slug'] as String? ?? '',
            groupLabel: entry['group_label'] as String? ?? '',
            optionLabel: entry['option_label'] as String? ?? '',
            delta: entry['delta'] as int? ?? 0,
            quantity: entry['qty'] as int? ?? 1,
          ),
    ];
  }
}

class CartRowDto {
  const CartRowDto(this._row);

  final Map<String, dynamic> _row;

  String get id => _row['id'] as String;
  String? get fulfillment => _row['fulfillment'] as String?;
  String? get paymentMethod => _row['payment_method'] as String?;
  String? get addressId => _row['address_id'] as String?;
  String? get note => _row['note'] as String?;
}

class OutletDto {
  const OutletDto(this._row, {required this.status});

  final Map<String, dynamic> _row;
  final OutletStatus status;

  OutletInfo toEntity() {
    return OutletInfo(
      name: _row['name'] as String,
      serviceFee: _row['service_fee'] as int? ?? 0,
      deliveryEnabled: _row['delivery_enabled'] as bool? ?? false,
      status: status,
      qrisStaticPayload: _row['qris_static_payload'] as String?,
    );
  }
}

class CheckoutQuoteDto {
  const CheckoutQuoteDto(this._row);

  final Map<String, dynamic> _row;

  CheckoutQuote toEntity() {
    return CheckoutQuote(
      subtotal: (_row['subtotal'] as num).toInt(),
      deliveryFee: (_row['delivery_fee'] as num).toInt(),
      serviceFee: (_row['service_fee'] as num).toInt(),
      total: (_row['total'] as num).toInt(),
      distanceKm: (_row['distance_km'] as num?)?.toDouble(),
    );
  }
}
