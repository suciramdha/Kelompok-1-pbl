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

  /// Route lama owner; diarahkan ke [owner] oleh guard router.
  static const staff = '/staff';

  static const owner = '/owner';
  static const ownerMenu = '/owner/menu';
  static const ownerMenuNew = '/owner/menu/new';
  static const ownerMenuEdit = '/owner/menu/:id/edit';
  static const ownerCategories = '/owner/categories';
  static const ownerCategoryNew = '/owner/categories/new';
  static const ownerCategoryEdit = '/owner/categories/:id/edit';
  static const ownerOptions = '/owner/options';
  static const ownerOptionGroupNew = '/owner/options/groups/new';
  static const ownerOptionGroupEdit = '/owner/options/groups/:id/edit';
  static const ownerOptionNew = '/owner/options/new';
  static const ownerOptionEdit = '/owner/options/:id/edit';
  static const ownerStock = '/owner/stock';
  static const ownerReports = '/owner/reports';
  static const ownerReportDetail = '/owner/reports/:id';
  static const ownerOutlet = '/owner/outlet';
  static const ownerOutletMap = '/owner/outlet/map';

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

  static String ownerMenuEditPath(String id) =>
      '/owner/menu/${Uri.encodeComponent(id)}/edit';

  static String ownerMenuSoldOutPath() => '$ownerMenu?status=soldout';

  static String ownerCategoryEditPath(String id) =>
      '/owner/categories/${Uri.encodeComponent(id)}/edit';

  static String ownerOptionGroupEditPath(String id) =>
      '/owner/options/groups/${Uri.encodeComponent(id)}/edit';

  static String ownerOptionEditPath(String id) =>
      '/owner/options/${Uri.encodeComponent(id)}/edit';

  static String ownerReportDetailPath(String id) =>
      '/owner/reports/${Uri.encodeComponent(id)}';
}
