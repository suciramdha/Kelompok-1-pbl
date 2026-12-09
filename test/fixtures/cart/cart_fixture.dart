// MOCK ONLY — seed cart untuk widget test; bukan sumber data aplikasi.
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
  serviceFee: 2000,
  fulfillment: FulfillmentMode.pickup,
  qrisStaticPayload: 'payload-statis-fixture',
);
