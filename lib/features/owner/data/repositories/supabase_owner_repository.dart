import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../../outlet/data/repositories/supabase_outlet_repository.dart';
import '../../../outlet/domain/entities/outlet_hours.dart';
import '../../domain/entities/owner_models.dart';
import '../../domain/repositories/owner_repository.dart';

class SupabaseOwnerRepository implements OwnerRepository {
  static const _categoryColumns = 'id, slug, name, sort_order, is_active';
  static const _legacyMenuColumns =
      'id, slug, name, description, category_id, base_price, '
      'compare_at_price, image_url, badge, cook_time_minutes, '
      'is_available, is_featured, sort_order';
  static const _menuColumns =
      '$_legacyMenuColumns, track_stock, stock_quantity, '
      'stock_low_threshold';
  static const _groupColumns =
      'id, slug, name, type, is_required, min_select, max_select, sort_order';
  static const _legacyOptionColumns =
      'id, group_id, slug, name, description, price_delta, icon_key, '
      'is_recommended, max_qty, sort_order, is_active, tag';
  static const _optionColumns = '$_legacyOptionColumns, stock_item_id';
  static const _stockItemColumns =
      'id, name, track_stock, quantity, low_threshold';
  static const _menuGroupColumns =
      'menu_id, group_id, sort_order, is_required_override, '
      'min_select_override, max_select_override';
  static const _menuOptionColumns =
      'menu_id, option_id, sort_order, price_delta_override, '
      'name_override, description_override';
  static const _outletColumns =
      'id, name, address_line, phone, latitude, longitude, '
      'delivery_enabled, delivery_fee_flat, service_fee, '
      'free_delivery_min, max_delivery_km, is_active, '
      'opening_time, closing_time, temporarily_closed, timezone';

  @override
  Future<OwnerSnapshot> fetchSnapshot() {
    return _guard(() async {
      try {
        return await _fetchSnapshot(stockSchema: true);
      } on PostgrestException catch (error) {
        if (!_isMissingStockSchema(error)) rethrow;
        // Sebelum migrasi stok, owner katalog lama tetap jalan. Halaman
        // Stok membaca stockSchemaAvailable=false sebagai gerbang migrasi.
        return _fetchSnapshot(stockSchema: false);
      }
    });
  }

  Future<OwnerSnapshot> _fetchSnapshot({required bool stockSchema}) async {
    final categoryRows = await supabaseClient
        .from('categories')
        .select(_categoryColumns)
        .order('sort_order')
        .order('name');
    final menuRows = await supabaseClient
        .from('menus')
        .select(stockSchema ? _menuColumns : _legacyMenuColumns)
        .order('sort_order')
        .order('name');
    final groupRows = await supabaseClient
        .from('option_groups')
        .select(_groupColumns)
        .order('sort_order')
        .order('name');
    final optionRows = await supabaseClient
        .from('options')
        .select(stockSchema ? _optionColumns : _legacyOptionColumns)
        .order('sort_order')
        .order('name');
    final stockRows = stockSchema
        ? await supabaseClient
              .from('stock_items')
              .select(_stockItemColumns)
              .order('name')
        : const <Map<String, dynamic>>[];
    final menuGroupRows = await supabaseClient
        .from('menu_option_groups')
        .select(_menuGroupColumns)
        .order('sort_order');
    final menuOptionRows = await supabaseClient
        .from('menu_options')
        .select(_menuOptionColumns)
        .order('sort_order');
    final outletRow = await supabaseClient
        .from('outlets')
        .select(_outletColumns)
        .order('created_at')
        .limit(1)
        .maybeSingle();
    final outletStatus = outletRow == null ? null : await _fetchOutletStatus();

    return OwnerSnapshot(
      categories: [for (final row in categoryRows) _category(row)],
      menus: [for (final row in menuRows) _menu(row)],
      groups: [for (final row in groupRows) _group(row)],
      options: [for (final row in optionRows) _option(row)],
      menuGroupLinks: [for (final row in menuGroupRows) _menuGroupLink(row)],
      menuOptionLinks: [for (final row in menuOptionRows) _menuOptionLink(row)],
      stockItems: [for (final row in stockRows) _stockItem(row)],
      stockSchemaAvailable: stockSchema,
      outlet: outletRow == null || outletStatus == null
          ? null
          : _outlet(outletRow, outletStatus),
    );
  }

  @override
  Future<String> saveCategory(OwnerCategoryInput input) {
    return _guard(() async {
      final values = <String, dynamic>{
        'name': input.name.trim(),
        'is_active': input.isActive,
      };
      if (input.id == null) {
        // Kategori baru selalu paling bawah. Nilai diambil segar dari
        // database, bukan snapshot form yang bisa basi.
        values['sort_order'] = await _nextSortOrder('categories');
        final row = await supabaseClient
            .from('categories')
            .insert(values)
            .select('id')
            .single();
        return row['id'] as String;
      }
      final row = await supabaseClient
          .from('categories')
          .update(values)
          .eq('id', input.id!)
          .select('id')
          .maybeSingle();
      if (row == null) throw const NotFound();
      return row['id'] as String;
    });
  }

  @override
  Future<void> setCategoryActive(String id, bool isActive) {
    return _guard(() async {
      final row = await supabaseClient
          .from('categories')
          .update({'is_active': isActive})
          .eq('id', id)
          .select('id')
          .maybeSingle();
      if (row == null) throw const NotFound();
    });
  }

  @override
  Future<void> reorderCategories(List<String> orderedIds) =>
      _reorder('categories', orderedIds);

  @override
  Future<void> deleteCategory(String id) {
    return _guard(() async {
      final menus = await supabaseClient
          .from('menus')
          .select('id')
          .eq('category_id', id)
          .limit(1);
      if (menus.isNotEmpty) throw const ValidationFailed();
      await supabaseClient.from('categories').delete().eq('id', id);
    });
  }

  @override
  Future<String> saveMenu(
    OwnerMenuInput input, {
    required Set<String> groupIds,
    required Set<String> optionIds,
  }) async {
    // Validasi ulang di repository: draft dari UI bukan satu-satunya jalur
    // masuk, dan bucket server tetap batas terakhir.
    final draft = input.imageDraft;
    if (draft != null) {
      try {
        OwnerMenuImageDraft.validated(draft.bytes);
      } on OwnerMenuImageValidationException {
        throw const ValidationFailed();
      }
    }

    String? existingCategoryId;
    String? existingImageUrl;
    if (input.id != null) {
      final existing = await _guard(
        () => supabaseClient
            .from('menus')
            .select('category_id, image_url')
            .eq('id', input.id!)
            .maybeSingle(),
      );
      if (existing == null) throw const NotFound();
      existingCategoryId = existing['category_id'] as String;
      existingImageUrl = existing['image_url'] as String?;
    }

    String? uploadedPath;
    String? finalImageUrl;
    if (draft != null) {
      uploadedPath = ownerMenuImageStoragePath(draft.extension);
      final path = uploadedPath;
      await _guard(
        () => supabaseClient.storage
            .from(ownerMenuImageBucket)
            .uploadBinary(
              path,
              draft.bytes,
              fileOptions: FileOptions(
                contentType: draft.contentType,
                upsert: false,
              ),
            ),
      );
      finalImageUrl = supabaseClient.storage
          .from(ownerMenuImageBucket)
          .getPublicUrl(path);
    } else if (input.removeImage) {
      finalImageUrl = null;
    } else {
      // Foto existing dipertahankan dari database, bukan dari input form.
      // Menu baru tanpa draft tidak menerima URL manual.
      finalImageUrl = existingImageUrl;
    }

    late final String menuId;
    try {
      menuId = await _guard(() async {
        final values = <String, dynamic>{
          'name': input.name.trim(),
          'description': _nullIfEmpty(input.description),
          'category_id': input.categoryId,
          'base_price': input.basePrice,
          'compare_at_price': input.compareAtPrice,
          'image_url': finalImageUrl,
          'badge': _nullIfEmpty(input.badge),
          'cook_time_minutes': input.cookTimeMinutes,
          'is_available': input.isAvailable,
          'is_featured': input.isFeatured,
        };
        if (input.id == null) {
          // Menu baru selalu paling bawah dalam kategorinya.
          values['sort_order'] = await _nextSortOrder(
            'menus',
            scopeColumn: 'category_id',
            scopeId: input.categoryId,
          );
          final row = await supabaseClient
              .from('menus')
              .insert(values)
              .select('id')
              .single();
          return row['id'] as String;
        }
        if (existingCategoryId != input.categoryId) {
          // Pindah kategori masuk paling bawah tujuan. Edit kategori sama
          // tidak mengirim sort_order sehingga urutan dipertahankan persis.
          values['sort_order'] = await _nextSortOrder(
            'menus',
            scopeColumn: 'category_id',
            scopeId: input.categoryId,
          );
        }
        final row = await supabaseClient
            .from('menus')
            .update(values)
            .eq('id', input.id!)
            .select('id')
            .maybeSingle();
        if (row == null) throw const NotFound();
        return row['id'] as String;
      });
    } catch (_) {
      // Menu gagal disimpan: file baru tidak boleh menjadi orphan.
      if (uploadedPath != null) {
        await _removeMenuImageBestEffort(uploadedPath);
      }
      rethrow;
    }

    if (input.trackStock != null) {
      try {
        await saveMenuStock(
          menuId: menuId,
          trackStock: input.trackStock!,
          quantity: input.stockQuantity ?? 0,
          lowThreshold: input.stockLowThreshold ?? 5,
          expectedQuantity: input.expectedStockQuantity,
        );
      } on AppFailure {
        throw OwnerPartialSaveFailure(menuId, imageUrl: finalImageUrl);
      }
    }

    // Menu sudah menunjuk foto final. File lama hanya dihapus bila memang
    // milik bucket foto menu; URL eksternal lama tidak pernah disentuh.
    if (draft != null || input.removeImage) {
      final oldPath = ownerMenuImagePathFromUrl(existingImageUrl);
      if (oldPath != null && oldPath != uploadedPath) {
        await _removeMenuImageBestEffort(oldPath);
      }
    }

    try {
      await _syncMenuLinks(menuId, groupIds: groupIds, optionIds: optionIds);
    } on AppFailure {
      throw OwnerPartialSaveFailure(menuId, imageUrl: finalImageUrl);
    } catch (_) {
      throw OwnerPartialSaveFailure(menuId, imageUrl: finalImageUrl);
    }
    return menuId;
  }

  Future<void> _removeMenuImageBestEffort(String path) async {
    try {
      await supabaseClient.storage.from(ownerMenuImageBucket).remove([path]);
    } catch (_) {
      // Menu sudah benar atau simpan sudah gagal dengan error aslinya.
      // File sisa dicatat sebagai orphan untuk cleanup, bukan menggagalkan
      // operasi owner yang sudah selesai.
    }
  }

  Future<void> _syncMenuLinks(
    String menuId, {
    required Set<String> groupIds,
    required Set<String> optionIds,
  }) {
    return _guard(() async {
      final groupRows = await supabaseClient
          .from('option_groups')
          .select('id, sort_order')
          .order('sort_order');
      final optionRows = await supabaseClient
          .from('options')
          .select('id, group_id, sort_order')
          .order('sort_order');
      final groupSort = {
        for (final row in groupRows)
          row['id'] as String: _asInt(row['sort_order']),
      };
      final optionSort = {
        for (final row in optionRows)
          row['id'] as String: _asInt(row['sort_order']),
      };
      final optionGroup = {
        for (final row in optionRows)
          row['id'] as String: row['group_id'] as String,
      };

      // Opsi hanya boleh ditawarkan bila grupnya ikut dipilih. Trigger DB
      // juga menjaga aturan ini; saring di sini agar pesan tidak mentah.
      final validOptionIds = optionIds
          .where((id) => groupIds.contains(optionGroup[id]))
          .toSet();
      if (validOptionIds.length != optionIds.length) {
        throw const ValidationFailed();
      }

      final existingGroupRows = await supabaseClient
          .from('menu_option_groups')
          .select(_menuGroupColumns)
          .eq('menu_id', menuId);
      final existingOptionRows = await supabaseClient
          .from('menu_options')
          .select(_menuOptionColumns)
          .eq('menu_id', menuId);
      final existingGroups = {
        for (final row in existingGroupRows)
          row['group_id'] as String: _menuGroupLink(row),
      };
      final existingOptions = {
        for (final row in existingOptionRows)
          row['option_id'] as String: _menuOptionLink(row),
      };

      if (groupIds.isNotEmpty) {
        await supabaseClient.from('menu_option_groups').upsert([
          for (final groupId in groupIds)
            {
              'menu_id': menuId,
              'group_id': groupId,
              'sort_order':
                  existingGroups[groupId]?.sortOrder ?? groupSort[groupId] ?? 0,
              'is_required_override':
                  existingGroups[groupId]?.isRequiredOverride,
              'min_select_override': existingGroups[groupId]?.minSelectOverride,
              'max_select_override': existingGroups[groupId]?.maxSelectOverride,
            },
        ], onConflict: 'menu_id,group_id');
      }

      if (validOptionIds.isNotEmpty) {
        await supabaseClient.from('menu_options').upsert([
          for (final optionId in validOptionIds)
            {
              'menu_id': menuId,
              'option_id': optionId,
              'sort_order':
                  existingOptions[optionId]?.sortOrder ??
                  optionSort[optionId] ??
                  0,
              'price_delta_override':
                  existingOptions[optionId]?.priceDeltaOverride,
              'name_override': existingOptions[optionId]?.nameOverride,
              'description_override':
                  existingOptions[optionId]?.descriptionOverride,
            },
        ], onConflict: 'menu_id,option_id');
      }

      final staleOptionIds = existingOptions.keys
          .where((id) => !validOptionIds.contains(id))
          .toList(growable: false);
      if (staleOptionIds.isNotEmpty) {
        await supabaseClient
            .from('menu_options')
            .delete()
            .eq('menu_id', menuId)
            .inFilter('option_id', staleOptionIds);
      }

      final staleGroupIds = existingGroups.keys
          .where((id) => !groupIds.contains(id))
          .toList(growable: false);
      if (staleGroupIds.isNotEmpty) {
        await supabaseClient
            .from('menu_option_groups')
            .delete()
            .eq('menu_id', menuId)
            .inFilter('group_id', staleGroupIds);
      }
    });
  }

  @override
  Future<void> setMenuAvailable(String id, bool isAvailable) =>
      _updateMenuFlag(id, 'is_available', isAvailable);

  @override
  Future<void> setMenuFeatured(String id, bool isFeatured) =>
      _updateMenuFlag(id, 'is_featured', isFeatured);

  @override
  Future<void> reorderMenus(List<String> orderedIds) =>
      _reorder('menus', orderedIds);

  Future<void> _updateMenuFlag(String id, String column, bool value) {
    return _guard(() async {
      final row = await supabaseClient
          .from('menus')
          .update({column: value})
          .eq('id', id)
          .select('id')
          .maybeSingle();
      if (row == null) throw const NotFound();
    });
  }

  @override
  Future<String> saveOptionGroup(OwnerOptionGroupInput input) {
    return _guard(() async {
      final values = <String, dynamic>{
        'name': input.name.trim(),
        'type': input.type,
        'is_required': input.isRequired,
        'min_select': input.minSelect,
        'max_select': input.maxSelect,
      };
      if (input.id == null) {
        // Grup baru selalu paling bawah; edit tidak mengirim sort_order
        // sehingga urutan existing dipertahankan persis.
        values['sort_order'] = await _nextSortOrder('option_groups');
        final row = await supabaseClient
            .from('option_groups')
            .insert(values)
            .select('id')
            .single();
        return row['id'] as String;
      }
      final row = await supabaseClient
          .from('option_groups')
          .update(values)
          .eq('id', input.id!)
          .select('id')
          .maybeSingle();
      if (row == null) throw const NotFound();
      return row['id'] as String;
    });
  }

  @override
  Future<void> reorderOptionGroups(List<String> orderedIds) =>
      _reorder('option_groups', orderedIds);

  @override
  Future<void> deleteOptionGroup(String id) {
    return _guard(() async {
      await supabaseClient.from('option_groups').delete().eq('id', id);
    });
  }

  @override
  Future<String> saveOption(OwnerOptionInput input) async {
    String? stockItemId = input.stockItemId;
    String? createdStockItemId;
    if (input.createStockItem) {
      createdStockItemId = await saveToppingStock(
        OwnerStockInput(
          name: input.stockName ?? input.name,
          trackStock: input.trackStock ?? false,
          quantity: input.stockQuantity ?? 0,
          lowThreshold: input.stockLowThreshold ?? 5,
        ),
      );
      stockItemId = createdStockItemId;
    } else if (stockItemId != null && input.trackStock != null) {
      await _guard(
        () => supabaseClient.rpc(
          'owner_set_topping_stock',
          params: {
            'p_stock_item_id': stockItemId,
            'p_name': input.stockName ?? input.name,
            'p_track_stock': input.trackStock,
            'p_quantity': input.stockQuantity ?? 0,
            'p_low_threshold': input.stockLowThreshold ?? 5,
            'p_expected_quantity': input.expectedStockQuantity,
          },
        ),
      );
    }
    try {
      return await _guard(() async {
        final values = <String, dynamic>{
          'group_id': input.groupId,
          'name': input.name.trim(),
          'description': _nullIfEmpty(input.description),
          'price_delta': input.priceDelta,
          'icon_key': _nullIfEmpty(input.iconKey),
          'is_recommended': input.isRecommended,
          'max_qty': input.maxQty,
          'is_active': input.isActive,
          'tag': _nullIfEmpty(input.tag),
          if (input.updateStockLink || input.createStockItem)
            'stock_item_id': stockItemId,
        };
        if (input.id == null) {
          // Opsi baru selalu paling bawah dalam grupnya. Edit tidak mengirim
          // sort_order sehingga urutan existing dipertahankan persis.
          values['sort_order'] = await _nextSortOrder(
            'options',
            scopeColumn: 'group_id',
            scopeId: input.groupId,
          );
          final row = await supabaseClient
              .from('options')
              .insert(values)
              .select('id')
              .single();
          return row['id'] as String;
        }
        final row = await supabaseClient
            .from('options')
            .update(values)
            .eq('id', input.id!)
            .select('id')
            .maybeSingle();
        if (row == null) throw const NotFound();
        return row['id'] as String;
      });
    } catch (_) {
      if (createdStockItemId != null) {
        try {
          await supabaseClient
              .from('stock_items')
              .delete()
              .eq('id', createdStockItemId);
        } catch (_) {
          // Stok baru belum tertaut; error simpan opsi asli tetap dilempar.
        }
      }
      rethrow;
    }
  }

  @override
  Future<void> setOptionActive(String id, bool isActive) {
    return _guard(() async {
      final row = await supabaseClient
          .from('options')
          .update({'is_active': isActive})
          .eq('id', id)
          .select('id')
          .maybeSingle();
      if (row == null) throw const NotFound();
    });
  }

  @override
  Future<void> reorderOptions(List<String> orderedIds) =>
      _reorder('options', orderedIds);

  @override
  Future<void> deleteOption(String id) {
    return _guard(() async {
      await supabaseClient.from('options').delete().eq('id', id);
    });
  }

  @override
  Future<void> adjustMenuStock(String id, int delta) {
    return _guard(
      () => supabaseClient.rpc(
        'owner_adjust_menu_stock',
        params: {'p_menu_id': id, 'p_delta': delta},
      ),
    );
  }

  @override
  Future<void> adjustToppingStock(String id, int delta) {
    return _guard(
      () => supabaseClient.rpc(
        'owner_adjust_topping_stock',
        params: {'p_stock_item_id': id, 'p_delta': delta},
      ),
    );
  }

  @override
  Future<String> saveToppingStock(OwnerStockInput input) {
    return _guard(() async {
      if (input.id == null) {
        final row = await supabaseClient
            .from('stock_items')
            .insert({
              'name': input.name.trim(),
              'track_stock': input.trackStock,
              'quantity': input.quantity,
              'low_threshold': input.lowThreshold,
            })
            .select('id')
            .single();
        return row['id'] as String;
      }
      await supabaseClient.rpc(
        'owner_set_topping_stock',
        params: {
          'p_stock_item_id': input.id,
          'p_name': input.name.trim(),
          'p_track_stock': input.trackStock,
          'p_quantity': input.quantity,
          'p_low_threshold': input.lowThreshold,
          'p_expected_quantity': input.expectedQuantity,
        },
      );
      return input.id!;
    });
  }

  @override
  Future<void> saveMenuStock({
    required String menuId,
    required bool trackStock,
    required int quantity,
    required int lowThreshold,
    int? expectedQuantity,
  }) {
    return _guard(
      () => supabaseClient.rpc(
        'owner_set_menu_stock',
        params: {
          'p_menu_id': menuId,
          'p_track_stock': trackStock,
          'p_quantity': quantity,
          'p_low_threshold': lowThreshold,
          'p_expected_quantity': expectedQuantity,
        },
      ),
    );
  }

  @override
  Future<void> updateOutlet(OwnerOutletInput input) {
    return _guard(() async {
      final row = await supabaseClient
          .from('outlets')
          .update({
            'name': input.name.trim(),
            'address_line': _nullIfEmpty(input.addressLine),
            'phone': _nullIfEmpty(input.phone),
            'latitude': input.latitude,
            'longitude': input.longitude,
            'delivery_enabled': input.deliveryEnabled,
            'delivery_fee_flat': input.deliveryFeeFlat,
            'service_fee': input.serviceFee,
            'free_delivery_min': input.freeDeliveryMin,
            'max_delivery_km': input.maxDeliveryKm,
            'opening_time': input.openingTime.databaseValue,
            'closing_time': input.closingTime.databaseValue,
            'temporarily_closed': input.temporarilyClosed,
            'timezone': 'Asia/Jakarta',
          })
          .eq('id', input.id)
          .select('id')
          .maybeSingle();
      if (row == null) throw const NotFound();
    });
  }

  /// Urutan berikutnya untuk data baru: maksimum scope saat ini + 10.
  ///
  /// Pola +10 sama dengan [_reorder]. Scope menu dibatasi kategori dan
  /// opsi dibatasi grup; kategori dan grup global. Query dilakukan tepat
  /// sebelum insert/update agar snapshot form lama tidak membuat data
  /// baru menyalip data lain.
  Future<int> _nextSortOrder(
    String table, {
    String? scopeColumn,
    String? scopeId,
  }) async {
    var query = supabaseClient.from(table).select('sort_order');
    if (scopeColumn != null && scopeId != null) {
      query = query.eq(scopeColumn, scopeId);
    }
    final row = await query
        .order('sort_order', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) return 10;
    return _asInt(row['sort_order']) + 10;
  }

  Future<void> _reorder(String table, List<String> orderedIds) {
    return _guard(() async {
      for (var index = 0; index < orderedIds.length; index++) {
        await supabaseClient
            .from(table)
            .update({'sort_order': (index + 1) * 10})
            .eq('id', orderedIds[index]);
      }
    });
  }

  OwnerCategory _category(Map<String, dynamic> row) => OwnerCategory(
    id: row['id'] as String,
    slug: row['slug'] as String,
    name: row['name'] as String,
    sortOrder: _asInt(row['sort_order']),
    isActive: row['is_active'] as bool,
  );

  OwnerMenu _menu(Map<String, dynamic> row) => OwnerMenu(
    id: row['id'] as String,
    slug: row['slug'] as String,
    name: row['name'] as String,
    description: (row['description'] as String?) ?? '',
    categoryId: row['category_id'] as String,
    basePrice: _asInt(row['base_price']),
    compareAtPrice: _asIntOrNull(row['compare_at_price']),
    imageUrl: row['image_url'] as String?,
    badge: row['badge'] as String?,
    cookTimeMinutes: _asIntOrNull(row['cook_time_minutes']),
    isAvailable: row['is_available'] as bool,
    isFeatured: row['is_featured'] as bool,
    sortOrder: _asInt(row['sort_order']),
    trackStock: row['track_stock'] as bool? ?? false,
    stockQuantity: _asIntOrNull(row['stock_quantity']) ?? 0,
    stockLowThreshold: _asIntOrNull(row['stock_low_threshold']) ?? 5,
  );

  OwnerOptionGroup _group(Map<String, dynamic> row) => OwnerOptionGroup(
    id: row['id'] as String,
    slug: row['slug'] as String,
    name: row['name'] as String,
    type: row['type'] as String,
    isRequired: row['is_required'] as bool,
    minSelect: _asInt(row['min_select']),
    maxSelect: _asIntOrNull(row['max_select']),
    sortOrder: _asInt(row['sort_order']),
  );

  OwnerOption _option(Map<String, dynamic> row) => OwnerOption(
    id: row['id'] as String,
    groupId: row['group_id'] as String,
    slug: row['slug'] as String,
    name: row['name'] as String,
    description: (row['description'] as String?) ?? '',
    priceDelta: _asInt(row['price_delta']),
    iconKey: row['icon_key'] as String?,
    isRecommended: row['is_recommended'] as bool,
    maxQty: _asInt(row['max_qty']),
    sortOrder: _asInt(row['sort_order']),
    isActive: row['is_active'] as bool,
    tag: row['tag'] as String?,
    stockItemId: row['stock_item_id'] as String?,
  );

  OwnerStockItem _stockItem(Map<String, dynamic> row) => OwnerStockItem(
    id: row['id'] as String,
    name: row['name'] as String,
    trackStock: row['track_stock'] as bool? ?? false,
    quantity: _asIntOrNull(row['quantity']) ?? 0,
    lowThreshold: _asIntOrNull(row['low_threshold']) ?? 5,
  );

  OwnerMenuGroupLink _menuGroupLink(Map<String, dynamic> row) =>
      OwnerMenuGroupLink(
        menuId: row['menu_id'] as String,
        groupId: row['group_id'] as String,
        sortOrder: _asInt(row['sort_order']),
        isRequiredOverride: row['is_required_override'] as bool?,
        minSelectOverride: _asIntOrNull(row['min_select_override']),
        maxSelectOverride: _asIntOrNull(row['max_select_override']),
      );

  OwnerMenuOptionLink _menuOptionLink(Map<String, dynamic> row) =>
      OwnerMenuOptionLink(
        menuId: row['menu_id'] as String,
        optionId: row['option_id'] as String,
        sortOrder: _asInt(row['sort_order']),
        priceDeltaOverride: _asIntOrNull(row['price_delta_override']),
        nameOverride: row['name_override'] as String?,
        descriptionOverride: row['description_override'] as String?,
      );

  Future<OutletStatus> _fetchOutletStatus() async {
    final result = await supabaseClient.rpc('outlet_status');
    if (result is! List || result.length != 1 || result.single is! Map) {
      throw const UnknownFailure();
    }
    return outletStatusFromRow((result.single as Map).cast<String, dynamic>());
  }

  OwnerOutlet _outlet(Map<String, dynamic> row, OutletStatus status) =>
      OwnerOutlet(
        id: row['id'] as String,
        name: row['name'] as String,
        addressLine: row['address_line'] as String?,
        phone: row['phone'] as String?,
        latitude: _asDoubleOrNull(row['latitude']),
        longitude: _asDoubleOrNull(row['longitude']),
        deliveryEnabled: row['delivery_enabled'] as bool,
        deliveryFeeFlat: _asInt(row['delivery_fee_flat']),
        serviceFee: _asInt(row['service_fee']),
        freeDeliveryMin: _asIntOrNull(row['free_delivery_min']),
        maxDeliveryKm: _asDoubleOrNull(row['max_delivery_km']),
        isActive: row['is_active'] as bool,
        status: status,
      );

  int _asInt(dynamic value) => (value as num).toInt();

  int? _asIntOrNull(dynamic value) =>
      value == null ? null : (value as num).toInt();

  double? _asDoubleOrNull(dynamic value) =>
      value == null ? null : (value as num).toDouble();

  String? _nullIfEmpty(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  bool _isMissingStockSchema(PostgrestException error) {
    final text = '${error.code} ${error.message} ${error.details}'
        .toLowerCase();
    return (error.code == '42703' ||
            error.code == 'PGRST200' ||
            error.code == 'PGRST204' ||
            error.code == '42P01') &&
        (text.contains('track_stock') ||
            text.contains('stock_quantity') ||
            text.contains('stock_low_threshold') ||
            text.contains('stock_item_id') ||
            text.contains('stock_items'));
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (error) {
      if (error.message == 'stock_changed') {
        throw const ConcurrentDataConflict();
      }
      if (error.message == 'stock_not_adjustable' ||
          error.message == 'invalid_stock' ||
          error.message == 'invalid_stock_delta') {
        throw const ValidationFailed();
      }
      throw switch (error.code) {
        '42501' => const PermissionDenied(),
        '23505' => const ConcurrentDataConflict(),
        '23503' || '23514' || '22P02' => const ValidationFailed(),
        'PGRST116' => const NotFound(),
        _ => const UnknownFailure(),
      };
    } on StorageException catch (error) {
      throw switch (error.statusCode) {
        '400' || '409' || '413' || '415' => const ValidationFailed(),
        '401' => const AuthRequired(),
        '403' => const PermissionDenied(),
        '404' => const NotFound(),
        _ => const NetworkFailure(),
      };
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const NetworkFailure();
    }
  }
}
