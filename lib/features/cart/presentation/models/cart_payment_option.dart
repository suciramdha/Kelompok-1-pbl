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

const cartPaymentOptions = <CartPaymentOption>[
  CartPaymentOption(
    id: 'qris',
    title: 'QRIS / E-Wallet',
    subtitle: 'GoPay, OVO, ShopeePay, DANA, BCA',
    tag: 'Bebas Biaya',
  ),
  CartPaymentOption(
    id: 'cash',
    title: 'Tunai / COD saat Tiba',
    subtitle: 'Siapkan uang pas ke driver',
  ),
];

const cartDefaultPaymentMethodId = 'qris';
