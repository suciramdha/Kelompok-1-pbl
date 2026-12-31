import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../domain/entities/catalog_menu.dart';
import '../../domain/entities/catalog_menu_summary.dart';
import '../../domain/entities/menu_detail.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../models/catalog_dto.dart';

class SupabaseCatalogRepository implements CatalogRepository {
  static const _categoryColumns = 'id, slug, name, sort_order';

  static const _legacyMenuColumns =
      'id, slug, name, description, category_id, base_price, '
      'compare_at_price, image_url, badge, cook_time_minutes, '
      'is_available, is_featured, sort_order';

  static const _menuColumns =
      '$_legacyMenuColumns, track_stock, stock_quantity, '
      'stock_low_threshold';

  static const _menuOptionLinkColumns =
      'menu_id, options!inner(slug, is_active, option_groups!inner(slug))';

  static const _legacyMenuDetailColumns =
      '$_legacyMenuColumns, menu_options('
      'sort_order, price_delta_override, name_override, description_override, '
      'options!inner('
      'id, group_id, slug, name, description, price_delta, icon_key, tag, '
      'is_recommended, max_qty, sort_order, is_active, '
      'option_groups!inner(id, slug, name, type, sort_order)))';

  static const _menuDetailColumns =
      '$_menuColumns, menu_options('
      'sort_order, price_delta_override, name_override, description_override, '
      'options!inner('
      'id, group_id, slug, name, description, price_delta, icon_key, tag, '
      'is_recommended, max_qty, sort_order, is_active, stock_item_id, '
      'stock_items(id, name, track_stock, quantity, low_threshold), '
      'option_groups!inner(id, slug, name, type, sort_order)))';

  @override
  Future<CatalogSnapshot> fetchSnapshot() {
    return _guard(() async {
      final categoryRows = await supabaseClient
          .from('categories')
          .select(_categoryColumns)
          .eq('is_active', true)
          .order('sort_order');

      final menuRows = await _withStockFallback(
        () => supabaseClient
            .from('menus')
            .select(_menuColumns)
            .order('sort_order'),
        () => supabaseClient
            .from('menus')
            .select(_legacyMenuColumns)
            .order('sort_order'),
      );

      final linkRows = await supabaseClient
          .from('menu_options')
          .select(_menuOptionLinkColumns);

      final categories = categoryRows.map(CategoryDto.fromRow).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      final links = linkRows.map(MenuOptionLinkDto.fromRow).toList();

      final activeCategoryIds = {
        for (final category in categories) category.id,
      };
      final menus = menuRows.map(MenuDto.fromRow).toList()
        ..sort((a, b) {
          final byCategory = _categoryOrder(
            categories,
            a.categoryId,
          ).compareTo(_categoryOrder(categories, b.categoryId));
          if (byCategory != 0) return byCategory;
          final bySort = a.sortOrder.compareTo(b.sortOrder);
          return bySort != 0 ? bySort : a.name.compareTo(b.name);
        });
      final visibleMenus = menus
          .where((menu) => activeCategoryIds.contains(menu.categoryId))
          .toList(growable: false);

      final spiceLevels = <String, List<int>>{};
      final groupSlugs = <String, Set<String>>{};
      for (final link in links) {
        if (!link.isActive) continue;
        groupSlugs
            .putIfAbsent(link.menuId, () => <String>{})
            .add(link.groupSlug);
        if (link.groupSlug == 'level-pedas') {
          final level = int.tryParse(
            link.optionSlug.replaceFirst('level-', ''),
          );
          if (level != null) {
            spiceLevels.putIfAbsent(link.menuId, () => <int>[]).add(level);
          }
        }
      }

      CatalogMenuSummary summarise(CatalogMenu menu) {
        final levels = [...?spiceLevels[menu.id]]..sort();
        final groups = groupSlugs[menu.id] ?? const <String>{};
        return CatalogMenuSummary(
          menu: menu,
          spiceLevels: levels,
          isCustomizable:
              groups.contains('kuah') &&
              groups.any((slug) => slug.startsWith('topping-')),
        );
      }

      final summaries = visibleMenus
          .map((menu) => summarise(menu.toEntity()))
          .toList(growable: false);

      final menusByCategory = <String, List<CatalogMenuSummary>>{};
      for (final summary in summaries) {
        menusByCategory
            .putIfAbsent(summary.menu.categoryId, () => <CatalogMenuSummary>[])
            .add(summary);
      }

      CatalogMenuSummary? featured;
      for (final summary in summaries) {
        if (!summary.menu.isFeatured) continue;
        featured = summary;
        break;
      }

      return CatalogSnapshot(
        categories: [for (final category in categories) category.toEntity()],
        menusByCategoryId: menusByCategory,
        menus: summaries,
        featured: featured,
      );
    });
  }

  @override
  Future<MenuDetail?> fetchMenuBySlug(String slug) {
    return _guard(() async {
      final row = await _withStockFallback(
        () => supabaseClient
            .from('menus')
            .select(_menuDetailColumns)
            .eq('slug', slug)
            .maybeSingle(),
        () => supabaseClient
            .from('menus')
            .select(_legacyMenuDetailColumns)
            .eq('slug', slug)
            .maybeSingle(),
      );
      return row == null ? null : MenuDetailDto.fromRow(row).toEntity();
    });
  }

  /// Sebelum migrasi stok diterapkan, katalog tetap bisa dibaca dengan
  /// kolom lama dan semua stok dianggap tidak dilacak. Hanya error skema
  /// stok yang dikenal yang memicu fallback; error lain tetap dilempar.
  Future<T> _withStockFallback<T>(
    Future<T> Function() withStock,
    Future<T> Function() legacy,
  ) async {
    try {
      return await withStock();
    } on PostgrestException catch (error) {
      if (!_isMissingStockSchema(error)) rethrow;
      return legacy();
    }
  }

  bool _isMissingStockSchema(PostgrestException error) {
    final text = '${error.code} ${error.message} ${error.details}'
        .toLowerCase();
    return (error.code == '42703' ||
            error.code == 'PGRST200' ||
            error.code == 'PGRST204') &&
        (text.contains('track_stock') ||
            text.contains('stock_quantity') ||
            text.contains('stock_low_threshold') ||
            text.contains('stock_item_id') ||
            text.contains('stock_items'));
  }

  int _categoryOrder(List<CategoryDto> categories, String categoryId) {
    for (final category in categories) {
      if (category.id == categoryId) return category.sortOrder;
    }
    return 1 << 30;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(error);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const NetworkFailure();
    }
  }

  AppFailure _mapPostgrestException(PostgrestException error) {
    return switch (error.code) {
      '42501' => const PermissionDenied(),
      'PGRST116' => const NotFound(),
      _ => const UnknownFailure(),
    };
  }
}
