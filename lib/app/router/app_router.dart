import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/app_bottom_nav.dart';
import '../../features/address/domain/entities/saved_address.dart';
import '../../features/address/presentation/pages/address_form_page.dart';
import '../../features/address/presentation/pages/address_list_page.dart';
import '../../features/address/presentation/pages/address_map_picker_page.dart';
import '../../features/auth/domain/entities/auth_session.dart';
import '../../features/auth/domain/entities/user_role.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/menu/presentation/pages/menu_customize_page.dart';
import '../../features/menu/presentation/pages/menu_detail_page.dart';
import '../../features/orders/presentation/pages/order_detail_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/orders/presentation/providers/orders_provider.dart';
import '../../features/payment/presentation/pages/qris_payment_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/kasir/presentation/pages/kasir_history_page.dart';
import '../../features/kasir/presentation/pages/kasir_order_board_page.dart';
import '../../features/kasir/presentation/pages/kasir_order_detail_page.dart';
import '../../features/kasir/presentation/pages/kasir_orders_page.dart';
import '../../features/kasir/presentation/pages/kasir_payment_page.dart';
import '../../features/owner/presentation/pages/owner_category_pages.dart';
import '../../features/owner/presentation/pages/owner_menu_pages.dart';
import '../../features/owner/presentation/pages/owner_option_pages.dart';
import '../../features/owner/presentation/pages/owner_outlet_page.dart';
import '../../features/owner/presentation/pages/owner_reports_page.dart';
import '../../features/owner/presentation/pages/owner_stock_page.dart';
import '../../features/owner/presentation/pages/owner_summary_page.dart';
import '../../features/owner/presentation/widgets/owner_widgets.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import 'app_routes.dart';

class _RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Memberi tahu router saat sesi/role berubah tanpa membuat ulang router.
final _routerRefreshProvider = Provider<ChangeNotifier>((ref) {
  final notifier = _RouterRefresh();
  ref.listen<AsyncValue<AuthSession?>>(
    authControllerProvider,
    (_, _) => notifier.refresh(),
  );
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Login wajib sebelum masuk aplikasi; setelah login selalu ke home per role.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(_routerRefreshProvider);

  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: refresh,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      // sessionProvider null saat loading maupun belum login, jadi loading harus ditahan.
      if (authState.isLoading) return null;

      final session = authState.value;
      final location = state.matchedLocation;
      final onAuthRoute =
          location == AppRoutes.login || location == AppRoutes.register;
      final onKasirRoute =
          location == AppRoutes.kasir ||
          location.startsWith('${AppRoutes.kasir}/');
      final onStaffRoute = location == AppRoutes.staff;
      final onOwnerRoute =
          location == AppRoutes.owner ||
          location.startsWith('${AppRoutes.owner}/');

      if (session == null) {
        return onAuthRoute ? null : AppRoutes.login;
      }
      if (onAuthRoute) {
        return switch (session.role) {
          UserRole.kasir => AppRoutes.kasir,
          UserRole.owner => AppRoutes.owner,
          UserRole.user => AppRoutes.home,
        };
      }
      if (session.role == UserRole.kasir) {
        return onKasirRoute ? null : AppRoutes.kasir;
      }
      if (session.role == UserRole.owner) {
        if (onStaffRoute) return AppRoutes.owner;
        return (onOwnerRoute || onKasirRoute) ? null : AppRoutes.owner;
      }
      return (onKasirRoute || onStaffRoute || onOwnerRoute)
          ? AppRoutes.home
          : null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterPage(),
      ),
      // Route lama owner tetap dikenal agar tautan lama diarahkan guard
      // ke /owner, bukan jatuh ke halaman tidak ditemukan.
      GoRoute(
        path: AppRoutes.staff,
        builder: (context, state) => const OwnerSummaryPage(),
      ),
      GoRoute(
        path: AppRoutes.owner,
        builder: (context, state) => const OwnerSummaryPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerMenuNew,
        builder: (context, state) => const OwnerMenuFormPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerMenuEdit,
        builder: (context, state) =>
            OwnerMenuFormPage(menuId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.ownerMenu,
        builder: (context, state) =>
            OwnerMenuPage(initialStatus: state.uri.queryParameters['status']),
      ),
      GoRoute(
        path: AppRoutes.ownerCategoryNew,
        builder: (context, state) => const OwnerCategoryFormPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerCategoryEdit,
        builder: (context, state) =>
            OwnerCategoryFormPage(categoryId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.ownerCategories,
        builder: (context, state) => const OwnerCategoriesPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerOptionGroupNew,
        builder: (context, state) => const OwnerOptionGroupFormPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerOptionGroupEdit,
        builder: (context, state) =>
            OwnerOptionGroupFormPage(groupId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.ownerOptionNew,
        builder: (context, state) => const OwnerOptionFormPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerOptionEdit,
        builder: (context, state) =>
            OwnerOptionFormPage(optionId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.ownerOptions,
        builder: (context, state) => const OwnerOptionsPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerStock,
        builder: (context, state) => const OwnerStockPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerReportDetail,
        builder: (context, state) =>
            OwnerReportDetailPage(orderId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.ownerReports,
        builder: (context, state) => const OwnerReportsPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerOutletMap,
        builder: (context, state) {
          final extra = state.extra;
          // Peta bersama pelanggan tetap tema global; jalur owner saja yang
          // dibungkus scope owner agar panel/sheet/atribusi netral-merah.
          return OwnerThemeScope(
            child: AddressMapPickerPage(
              args: extra is AddressPickerArgs ? extra : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.ownerOutlet,
        builder: (context, state) => const OwnerOutletPage(),
      ),
      GoRoute(
        path: AppRoutes.kasir,
        builder: (context, state) => const KasirOrderBoardPage(),
      ),
      // Sebelum detail: segmen tetap tidak boleh terbaca sebagai id pesanan.
      GoRoute(
        path: AppRoutes.kasirOrders,
        builder: (context, state) => const KasirOrdersPage(),
      ),
      GoRoute(
        path: AppRoutes.kasirHistory,
        builder: (context, state) => const KasirHistoryPage(),
      ),
      GoRoute(
        path: AppRoutes.kasirPayment,
        builder: (context, state) => KasirPaymentPage(
          initialOrderId: state.uri.queryParameters['order'],
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.orders,
                builder: (context, state) => const OrdersPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.kasirOrderDetail,
        builder: (context, state) =>
            KasirOrderDetailPage(orderId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.menuDetail,
        builder: (context, state) => MenuDetailPage(
          id: state.pathParameters['id'] ?? '',
          editItemId: state.uri.queryParameters['edit'],
        ),
      ),
      GoRoute(
        path: AppRoutes.menuCustomize,
        builder: (context, state) => MenuCustomizePage(
          id: state.pathParameters['id'] ?? '',
          editItemId: state.uri.queryParameters['edit'],
        ),
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) => const CartPage(),
      ),
      GoRoute(
        path: AppRoutes.qrisPayment,
        builder: (context, state) => QrisPaymentPage(
          orderNumber: state.uri.queryParameters['order'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.orderTracking,
        builder: (context, state) =>
            OrderDetailPage(orderId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.profileEdit,
        builder: (context, state) => const EditProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.profileAddresses,
        builder: (context, state) => const AddressListPage(),
      ),
      GoRoute(
        path: AppRoutes.profileAddressNew,
        builder: (context, state) => const AddressFormPage(),
      ),
      GoRoute(
        path: AppRoutes.profileAddressEdit,
        builder: (context, state) =>
            AddressFormPage(addressId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.profileAddressPicker,
        builder: (context, state) {
          final extra = state.extra;
          return AddressMapPickerPage(
            args: extra is AddressPickerArgs ? extra : null,
          );
        },
      ),
    ],
  );
});

class _AppShell extends ConsumerWidget {
  const _AppShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeOrders = ref.watch(activeOrdersCountProvider);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: navigationShell.currentIndex,
        ordersBadgeCount: activeOrders,
        onTap: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
