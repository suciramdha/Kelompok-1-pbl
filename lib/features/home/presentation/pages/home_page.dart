import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/constants/remote_images.dart';
import '../../../../core/layout/app_sticky_order_bar.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../address/presentation/providers/address_provider.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../outlet/presentation/providers/outlet_providers.dart';
import '../models/dish_model.dart';
import '../models/home_catalog.dart';
import '../providers/home_catalog_provider.dart';
import '../providers/home_filter_provider.dart';
import '../widgets/category_filter_bar.dart';
import '../widgets/featured_card.dart';
import '../widgets/hero_banner.dart';
import '../widgets/home_header.dart';
import '../widgets/home_search_field.dart';
import '../widgets/menu_section.dart';
import '../../../outlet/domain/entities/outlet_hours.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(homeFilterProvider);
    final cart = ref.watch(cartProvider).value;
    final primaryAddress = ref.watch(primaryAddressProvider);
    final catalog = ref.watch(homeCatalogProvider);
    final outletStatus = ref.watch(outletStatusProvider);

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
      outletStatus: outletStatus.value,
      outletStatusLoading: outletStatus.isLoading,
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
          outletStatus: outletStatus.value,
          outletStatusLoading: outletStatus.isLoading,
        );
      },
    );
  }
}

class _HomeContent extends StatefulWidget {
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
    required this.outletStatus,
    required this.outletStatusLoading,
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
  final OutletStatus? outletStatus;
  final bool outletStatusLoading;

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  final _searchController = TextEditingController();
  String _query = '';

  bool get _isSearching => _query.trim().isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final data = widget.data;
    final address = widget.address;
    final cartCount = widget.cartCount;
    final cartTotal = widget.cartTotal;
    final onFilter = widget.onFilter;
    final onDishTap = widget.onDishTap;
    final onAddressTap = widget.onAddressTap;
    final onNotifications = widget.onNotifications;
    final onCartTap = widget.onCartTap;
    final outletStatus = widget.outletStatus;
    final outletStatusLoading = widget.outletStatusLoading;
    final featured = data.featured;
    final effectiveSelected = data.categories.contains(selected)
        ? selected
        : HomeCategory.all;
    final showFeatured =
        featured != null &&
        dishMatchesSearchQuery(featured, _query) &&
        (effectiveSelected.isAll ||
            effectiveSelected.id == featured.category.id);
    final sections = <Widget>[
      if (showFeatured) ...[
        _FeaturedSection(dish: featured, onTap: () => onDishTap(featured)),
        SizedBox(height: context.spacing.lg),
      ],
      for (final category in data.categories)
        if (!category.isAll &&
            (effectiveSelected.isAll || effectiveSelected.id == category.id))
          ..._section(
            context,
            category: category,
            title: _sectionTitle(category),
            icon: _sectionIcon(category),
            layout: category.slug == 'cemilan'
                ? MenuSectionLayout.snackGrid
                : MenuSectionLayout.list,
            excludeDishId: showFeatured ? featured.id : null,
          ),
    ];

    return Column(
      children: [
        HomeHeader(
          address: address,
          outletStatus: outletStatus,
          outletStatusLoading: outletStatusLoading,
          onNotifications: onNotifications,
          onChangeAddress: onAddressTap,
        ),
        Expanded(
          child: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      context.spacing.margin,
                      context.spacing.lg,
                      context.spacing.margin,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: HomeSearchField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        onClear: _clearSearch,
                      ),
                    ),
                  ),
                  if (featured != null && !_isSearching)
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
                      selected: effectiveSelected,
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
                      delegate: SliverChildListDelegate(
                        sections.isEmpty && _isSearching
                            ? [_SearchEmptyState(onClear: _clearSearch)]
                            : sections,
                      ),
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

  String _sectionTitle(HomeCategory category) => switch (category.slug) {
    'makanan' => 'Makanan & Menu Pedas',
    'cemilan' => 'Camilan Renyah & Teman Ngedot',
    'minuman' => 'Pereda Pedas & Minuman Segar',
    _ => category.label,
  };

  IconData _sectionIcon(HomeCategory category) => switch (category.slug) {
    'seblak' => Icons.soup_kitchen_rounded,
    'makanan' => Icons.restaurant_menu_rounded,
    'cemilan' => Icons.cookie_outlined,
    'minuman' => Icons.local_drink_outlined,
    _ => Icons.restaurant_rounded,
  };

  List<Widget> _section(
    BuildContext context, {
    required HomeCategory category,
    required String title,
    required IconData icon,
    MenuSectionLayout layout = MenuSectionLayout.list,
    String? excludeDishId,
  }) {
    final dishes = widget.data.dishesFor(
      category,
      query: _query,
      excludeDishId: excludeDishId,
    );
    if (dishes.isEmpty) return const [];
    return [
      MenuSection(
        title: title,
        icon: icon,
        dishes: dishes,
        layout: layout,
        onDishTap: widget.onDishTap,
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

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.spacing.xl),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: context.radius.xlRadius,
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 34,
              color: scheme.primary,
            ),
          ),
          SizedBox(height: context.spacing.lg),
          Text(
            'Menu tidak ditemukan',
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium,
          ),
          SizedBox(height: context.spacing.sm),
          Text(
            'Coba kata kunci lain atau hapus pencarian.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.spacing.xl),
          AppButton(label: 'Hapus pencarian', onPressed: onClear),
        ],
      ),
    );
  }
}
