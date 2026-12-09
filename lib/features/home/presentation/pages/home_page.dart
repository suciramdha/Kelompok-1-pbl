import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/constants/remote_images.dart';
import '../../../../core/layout/app_sticky_order_bar.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../address/presentation/providers/address_provider.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../models/dish_model.dart';
import '../models/home_catalog.dart';
import '../providers/home_catalog_provider.dart';
import '../providers/home_filter_provider.dart';
import '../widgets/category_filter_bar.dart';
import '../widgets/featured_card.dart';
import '../widgets/hero_banner.dart';
import '../widgets/home_header.dart';
import '../widgets/menu_section.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(homeFilterProvider);
    final cart = ref.watch(cartProvider).value;
    final primaryAddress = ref.watch(primaryAddressProvider);
    final catalog = ref.watch(homeCatalogProvider);

    void showInfo(String message) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }

    void openDish(DishModel dish) {
      context.push(
        dish.isCustomizable
            ? AppRoutes.customizePath(dish.id)
            : AppRoutes.menuPath(dish.id),
      );
    }

    void retry() => ref.invalidate(homeCatalogProvider);

    final header = HomeHeader(
      address: primaryAddress?.addressLine,
      onNotifications: () => showInfo('Belum ada notifikasi baru.'),
      onChangeAddress: () => context.push(AppRoutes.profileAddresses),
    );

    return catalog.when(
      loading: () => Column(
        children: [
          header,
          const Expanded(child: Center(child: CircularProgressIndicator())),
        ],
      ),
      error: (_, _) => Column(
        children: [
          header,
          Expanded(
            child: AppEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Katalog gagal dimuat',
              message: 'Periksa koneksi internet lalu coba lagi.',
              actionLabel: 'Coba Lagi',
              onAction: retry,
            ),
          ),
        ],
      ),
      data: (data) {
        if (data.isEmpty) {
          return Column(
            children: [
              header,
              Expanded(
                child: AppEmptyState(
                  icon: Icons.restaurant_menu_rounded,
                  title: 'Katalog belum tersedia',
                  message:
                      'Menu akan tampil setelah owner menambahkan katalog.',
                  actionLabel: 'Coba Lagi',
                  onAction: retry,
                ),
              ),
            ],
          );
        }
        return _HomeContent(
          selected: selected,
          data: data,
          address: primaryAddress?.addressLine,
          cartCount: cart?.itemCount ?? 0,
          cartTotal: cart?.total ?? 0,
          onFilter: (category) =>
              ref.read(homeFilterProvider.notifier).select(category),
          onDishTap: openDish,
          onAddressTap: () => context.push(AppRoutes.profileAddresses),
          onNotifications: () => showInfo('Belum ada notifikasi baru.'),
          onCartTap: () => context.push(AppRoutes.cart),
        );
      },
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this.selected,
    required this.data,
    required this.address,
    required this.cartCount,
    required this.cartTotal,
    required this.onFilter,
    required this.onDishTap,
    required this.onAddressTap,
    required this.onNotifications,
    required this.onCartTap,
  });

  final HomeCategory selected;
  final HomeCatalog data;
  final String? address;
  final int cartCount;
  final int cartTotal;
  final ValueChanged<HomeCategory> onFilter;
  final ValueChanged<DishModel> onDishTap;
  final VoidCallback onAddressTap;
  final VoidCallback onNotifications;
  final VoidCallback onCartTap;

  @override
  Widget build(BuildContext context) {
    final featured = data.featured;
    final sections = <Widget>[
      if (featured != null &&
          (selected == HomeCategory.all ||
              selected == HomeCategory.seblak)) ...[
        _FeaturedSection(dish: featured, onTap: () => onDishTap(featured)),
        SizedBox(height: context.spacing.lg),
      ],
      if (selected == HomeCategory.all || selected == HomeCategory.food)
        ..._section(
          context,
          category: HomeCategory.food,
          title: 'Makanan & Menu Pedas',
          icon: Icons.restaurant_menu_rounded,
        ),
      if (selected == HomeCategory.all || selected == HomeCategory.snack)
        ..._section(
          context,
          category: HomeCategory.snack,
          title: 'Camilan Renyah & Teman Ngedot',
          icon: Icons.cookie_outlined,
          layout: MenuSectionLayout.snackGrid,
        ),
      if (selected == HomeCategory.all || selected == HomeCategory.drink)
        ..._section(
          context,
          category: HomeCategory.drink,
          title: 'Pereda Pedas & Minuman Segar',
          icon: Icons.local_drink_outlined,
        ),
    ];

    return Column(
      children: [
        HomeHeader(
          address: address,
          onNotifications: onNotifications,
          onChangeAddress: onAddressTap,
        ),
        Expanded(
          child: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  if (featured != null)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        context.spacing.margin,
                        context.spacing.lg,
                        context.spacing.margin,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: HeroBanner(onCta: () => onDishTap(featured)),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: SizedBox(height: context.spacing.lg),
                  ),
                  SliverToBoxAdapter(
                    child: CategoryFilterBar(
                      categories: data.categories,
                      selected: selected,
                      onSelected: onFilter,
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      context.spacing.margin,
                      context.spacing.lg,
                      context.spacing.margin,
                      0,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate(sections),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 108)),
                ],
              ),
              if (cartCount > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AppStickyOrderBar(
                    itemCount: cartCount,
                    total: cartTotal,
                    onTap: onCartTap,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _section(
    BuildContext context, {
    required HomeCategory category,
    required String title,
    required IconData icon,
    MenuSectionLayout layout = MenuSectionLayout.list,
  }) {
    final dishes = data.dishesByCategory[category] ?? const <DishModel>[];
    if (dishes.isEmpty) return const [];
    return [
      MenuSection(
        title: title,
        icon: icon,
        dishes: dishes,
        layout: layout,
        onDishTap: onDishTap,
      ),
      SizedBox(height: context.spacing.lg),
    ];
  }
}

class _FeaturedSection extends StatelessWidget {
  const _FeaturedSection({required this.dish, required this.onTap});

  final DishModel dish;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: context.radius.baseRadius,
              ),
              child: Icon(
                Icons.local_fire_department_rounded,
                size: 18,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Menu Juara & Best Seller',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        FeaturedCard(
          dish: dish,
          imageUrl: RemoteImages.dish(dish.imageSeed, width: 900, height: 600),
          isAvailable: dish.isAvailable,
          onTap: onTap,
        ),
      ],
    );
  }
}
