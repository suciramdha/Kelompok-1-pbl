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
import '../../features/kasir/presentation/pages/kasir_order_board_page.dart';
import '../../features/kasir/presentation/pages/kasir_order_detail_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/staff/presentation/staff_placeholder_page.dart';
import 'app_routes.dart';

class _RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Memberi tahu router saat sesi/role berubah tanpa membuat ulang router.
final _routerRefreshProvider = Provider<ChangeNotifier>((ref) {
  final notifier = _RouterRefresh();
  ref.listen<AuthSession?>(sessionProvider, (_, _) => notifier.refresh());
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Role nyata menentukan tujuan: kasir ke dashboard POS, owner ke
/// placeholder staf, sisanya ke shell pelanggan. Belum login tetap boleh
/// membaca katalog.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(_routerRefreshProvider);

  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final role = ref.read(sessionProvider)?.role;
      final location = state.matchedLocation;
      final onKasirRoute =
          location == AppRoutes.kasir ||
          location.startsWith('${AppRoutes.kasir}/');
      final onStaffRoute = location == AppRoutes.staff;

      if (role == UserRole.kasir) {
        return onKasirRoute ? null : AppRoutes.kasir;
      }
      if (role == UserRole.owner) {
        return onStaffRoute ? null : AppRoutes.staff;
      }
      return (onKasirRoute || onStaffRoute) ? AppRoutes.home : null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.staff,
        builder: (context, state) => const StaffPlaceholderPage(),
      ),
      GoRoute(
        path: AppRoutes.kasir,
        builder: (context, state) => const KasirOrderBoardPage(),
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
