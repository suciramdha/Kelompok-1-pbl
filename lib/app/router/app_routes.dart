abstract final class AppRoutes {
  static const login = '/login';
  static const register = '/register';

  static const home = '/home';
  static const orders = '/orders';
  static const profile = '/profile';
  static const profileEdit = '/profile/edit';
  static const profileAddresses = '/profile/addresses';
  static const profileAddressNew = '/profile/addresses/new';
  static const profileAddressEdit = '/profile/addresses/:id/edit';
  static const profileAddressPicker = '/profile/addresses/picker';

  /// Halaman placeholder owner sampai layar M6 selesai.
  static const staff = '/staff';

  /// Dashboard kasir POS (M6).
  static const kasir = '/kasir';
  static const kasirOrders = '/kasir/orders';
  static const kasirHistory = '/kasir/history';
  static const kasirPayment = '/kasir/payment';
  static const kasirOrderDetail = '/kasir/:id';

  static const menuDetail = '/menu/:id';
  static const menuCustomize = '/menu/:id/customize';
  static const cart = '/cart';
  static const qrisPayment = '/cart/payment';
  static const orderTracking = '/orders/:id/tracking';

  static String menuPath(String id) => '/menu/${Uri.encodeComponent(id)}';

  static String customizePath(String id) => '${menuPath(id)}/customize';

  static String trackingPath(String id) =>
      '/orders/${Uri.encodeComponent(id)}/tracking';

  static String kasirOrderDetailPath(String id) =>
      '/kasir/${Uri.encodeComponent(id)}';

  static String kasirPaymentPath(String orderId) =>
      '$kasirPayment?order=${Uri.encodeComponent(orderId)}';

  static String qrisPaymentPath(String orderNumber) =>
      '/cart/payment?order=${Uri.encodeComponent(orderNumber)}';

  static String addressEditPath(String id) =>
      '/profile/addresses/${Uri.encodeComponent(id)}/edit';
}
