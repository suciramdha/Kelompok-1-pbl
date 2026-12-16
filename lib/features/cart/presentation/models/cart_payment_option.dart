class CartPaymentOption {
  const CartPaymentOption({
    required this.id,
    required this.title,
    required this.subtitle,
    this.tag,
  });

  final String id;
  final String title;
  final String subtitle;
  final String? tag;
}

const _qrisOption = CartPaymentOption(
  id: 'qris',
  title: 'QRIS / E-Wallet',
  subtitle: 'GoPay, OVO, ShopeePay, DANA, BCA',
  tag: 'Bebas Biaya',
);

/// Metode yang dikenal keranjang, apa pun cara pengambilannya.
const cartPaymentOptions = <CartPaymentOption>[
  _qrisOption,
  CartPaymentOption(id: 'cash', title: 'Tunai', subtitle: ''),
];

/// Copy tunai mengikuti cara pengambilan: driver hanya untuk delivery.
List<CartPaymentOption> cartPaymentOptionsFor({required bool isDelivery}) {
  return [
    _qrisOption,
    isDelivery
        ? const CartPaymentOption(
            id: 'cash',
            title: 'Tunai / COD saat Tiba',
            subtitle: 'Siapkan uang pas ke driver',
          )
        : const CartPaymentOption(
            id: 'cash',
            title: 'Tunai',
            subtitle: 'Bayar saat mengambil pesanan di outlet',
          ),
  ];
}

const cartDefaultPaymentMethodId = 'qris';
