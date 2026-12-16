// MOCK ONLY — seed cart untuk widget test; bukan sumber data aplikasi.
import 'package:lokuak/features/cart/domain/entities/checkout_quote.dart';
import 'package:lokuak/features/cart/presentation/models/cart_line_item.dart';
import 'package:lokuak/features/cart/presentation/providers/cart_provider.dart';

const cartStateFixture = CartState(
  items: [
    CartLineItem(
      id: 'cart-item-fixture',
      menuId: 'menu-fixture',
      name: 'Mie Rawit Hijau',
      imageSeed: 'mie-rawit-hijau',
      unitPrice: 20000,
      optionLines: [
        CartItemOptionLine(
          label: 'Tingkat Kepedasan',
          values: ['Level 1 - Pedas Santai'],
        ),
      ],
      canEdit: true,
    ),
  ],
  quote: CheckoutQuote(
    subtotal: 20000,
    deliveryFee: 0,
    serviceFee: 2000,
    total: 22000,
  ),
  fulfillment: FulfillmentMode.pickup,
  qrisStaticPayload: 'payload-statis-fixture',
);
