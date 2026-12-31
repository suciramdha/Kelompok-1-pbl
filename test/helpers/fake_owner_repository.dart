// MOCK ONLY — fixture test; bukan sumber data aplikasi.
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order_item.dart';
import 'package:lokuak/features/owner/domain/entities/owner_models.dart';
import 'package:lokuak/features/outlet/domain/entities/outlet_hours.dart';
import 'package:lokuak/features/owner/domain/repositories/owner_repository.dart';

OwnerSnapshot fakeOwnerSnapshot() {
  return OwnerSnapshot(
    categories: [
      OwnerCategory(
        id: 'cat-seblak',
        slug: 'seblak',
        name: 'Seblak',
        sortOrder: 10,
        isActive: true,
      ),
      OwnerCategory(
        id: 'cat-paket',
        slug: 'paket-hemat',
        name: 'Paket Hemat',
        sortOrder: 20,
        isActive: true,
      ),
      OwnerCategory(
        id: 'cat-off',
        slug: 'musiman',
        name: 'Musiman',
        sortOrder: 30,
        isActive: false,
      ),
    ],
    menus: [
      OwnerMenu(
        id: 'menu-1',
        slug: 'seblak-original',
        name: 'Seblak Original',
        description: 'Seblak kuah kencur.',
        categoryId: 'cat-seblak',
        basePrice: 15000,
        isAvailable: true,
        isFeatured: true,
        sortOrder: 10,
        badge: 'Best Seller',
        cookTimeMinutes: 10,
      ),
      OwnerMenu(
        id: 'menu-2',
        slug: 'seblak-telur',
        name: 'Seblak Telur',
        description: 'Seblak dengan telur.',
        categoryId: 'cat-seblak',
        basePrice: 17000,
        isAvailable: false,
        isFeatured: false,
        sortOrder: 20,
      ),
      OwnerMenu(
        id: 'menu-3',
        slug: 'paket-berdua',
        name: 'Paket Berdua',
        description: 'Dua porsi hemat.',
        categoryId: 'cat-paket',
        basePrice: 28000,
        isAvailable: true,
        isFeatured: false,
        sortOrder: 10,
        trackStock: true,
        stockQuantity: 8,
        stockLowThreshold: 5,
      ),
    ],
    groups: [
      OwnerOptionGroup(
        id: 'group-pedas',
        slug: 'level-pedas',
        name: 'Level Pedas',
        type: 'single',
        isRequired: true,
        minSelect: 1,
        maxSelect: 1,
        sortOrder: 10,
      ),
      OwnerOptionGroup(
        id: 'group-topping',
        slug: 'topping',
        name: 'Topping',
        type: 'multi',
        isRequired: false,
        minSelect: 0,
        sortOrder: 20,
      ),
    ],
    options: [
      OwnerOption(
        id: 'option-pedas-1',
        groupId: 'group-pedas',
        slug: 'level-1',
        name: 'Level 1',
        description: '',
        priceDelta: 0,
        isRecommended: false,
        maxQty: 1,
        sortOrder: 10,
        isActive: true,
      ),
      OwnerOption(
        id: 'option-telur',
        groupId: 'group-topping',
        slug: 'telur',
        name: 'Telur',
        description: '',
        priceDelta: 4000,
        isRecommended: true,
        maxQty: 3,
        sortOrder: 10,
        isActive: true,
        tag: 'Favorit',
        stockItemId: 'stock-telur',
      ),
      OwnerOption(
        id: 'option-off',
        groupId: 'group-topping',
        slug: 'keju',
        name: 'Keju',
        description: '',
        priceDelta: 5000,
        isRecommended: false,
        maxQty: 2,
        sortOrder: 20,
        isActive: false,
      ),
    ],
    menuGroupLinks: [
      OwnerMenuGroupLink(
        menuId: 'menu-1',
        groupId: 'group-pedas',
        sortOrder: 10,
      ),
      OwnerMenuGroupLink(
        menuId: 'menu-1',
        groupId: 'group-topping',
        sortOrder: 20,
      ),
    ],
    menuOptionLinks: [
      OwnerMenuOptionLink(
        menuId: 'menu-1',
        optionId: 'option-pedas-1',
        sortOrder: 10,
      ),
      OwnerMenuOptionLink(
        menuId: 'menu-1',
        optionId: 'option-telur',
        sortOrder: 20,
      ),
      OwnerMenuOptionLink(
        menuId: 'menu-1',
        optionId: 'option-off',
        sortOrder: 30,
      ),
    ],
    stockItems: [
      OwnerStockItem(
        id: 'stock-telur',
        name: 'Telur',
        trackStock: true,
        quantity: 3,
        lowThreshold: 5,
      ),
      OwnerStockItem(
        id: 'stock-ceker',
        name: 'Ceker',
        trackStock: false,
        quantity: 0,
        lowThreshold: 5,
      ),
    ],
    outlet: OwnerOutlet(
      id: 'outlet-1',
      name: 'Seblak Lokuak',
      addressLine: 'Jl. Kampus PNP',
      phone: '081234567890',
      latitude: -0.50567,
      longitude: 100.778793,
      deliveryEnabled: true,
      deliveryFeeFlat: 8000,
      serviceFee: 2000,
      freeDeliveryMin: 50000,
      maxDeliveryKm: 8,
      isActive: true,
      status: const OutletHours().statusAt(DateTime.utc(2026, 12, 29, 5)),
    ),
  );
}

PlacedOrder fakeOwnerOrder({
  required String id,
  required String orderNumber,
  required DateTime createdAt,
  String status = 'completed',
  String paymentStatus = 'paid',
  String paymentMethod = 'qris',
  String fulfillment = 'pickup',
  String customerName = 'Ayu',
  String itemName = 'Seblak Original',
  int quantity = 1,
  int total = 17000,
}) {
  return PlacedOrder(
    id: id,
    orderNumber: orderNumber,
    status: status,
    paymentStatus: paymentStatus,
    paymentMethod: paymentMethod,
    fulfillment: fulfillment,
    customerName: customerName,
    customerPhone: '081234567890',
    subtotal: total - 2000,
    deliveryFee: fulfillment == 'delivery' ? 8000 : 0,
    serviceFee: 2000,
    total: total,
    createdAt: createdAt,
    updatedAt: createdAt,
    items: [
      PlacedOrderItem(
        id: 'item-$id',
        menuId: 'menu-1',
        nameSnapshot: itemName,
        unitPriceSnapshot: total - 2000,
        quantity: quantity,
        isCustomize: false,
        lineTotal: total - 2000,
        createdAt: createdAt,
      ),
    ],
  );
}

List<PlacedOrder> fakeOwnerOrders({DateTime? now}) {
  final base = now ?? DateTime.now();
  final today = DateTime(base.year, base.month, base.day, 11);
  return [
    fakeOwnerOrder(
      id: 'order-1',
      orderNumber: 'SLK-001',
      createdAt: today,
      quantity: 2,
      total: 32000,
    ),
    fakeOwnerOrder(
      id: 'order-2',
      orderNumber: 'SLK-002',
      createdAt: today.subtract(const Duration(hours: 1)),
      status: 'cooking',
      paymentStatus: 'unpaid',
      paymentMethod: 'cash',
      fulfillment: 'delivery',
      customerName: 'Budi',
      itemName: 'Paket Berdua',
      total: 38000,
    ),
    fakeOwnerOrder(
      id: 'order-3',
      orderNumber: 'SLK-003',
      createdAt: today.subtract(const Duration(days: 1)),
      status: 'cancelled',
      paymentStatus: 'waiting_confirmation',
      customerName: 'Citra',
      total: 17000,
    ),
  ];
}

class FakeOwnerRepository implements OwnerRepository {
  FakeOwnerRepository({OwnerSnapshot? snapshot})
    : snapshot = _copySnapshot(snapshot ?? fakeOwnerSnapshot());

  OwnerSnapshot snapshot;
  final List<String> actions = [];
  OwnerMenuInput? savedMenu;
  Set<String>? savedMenuGroupIds;
  Set<String>? savedMenuOptionIds;
  OwnerCategoryInput? savedCategory;
  OwnerOptionGroupInput? savedGroup;
  OwnerOptionInput? savedOption;
  OwnerOutletInput? savedOutlet;
  final List<String> uploadedMenuImagePaths = [];
  final List<String> deletedMenuImagePaths = [];
  bool failNextSaveMenu = false;
  bool failNextMenuImageUpload = false;
  int _nextId = 1;
  int _nextImageId = 1;

  static OwnerSnapshot _copySnapshot(OwnerSnapshot source) {
    return OwnerSnapshot(
      categories: [...source.categories],
      menus: [...source.menus],
      groups: [...source.groups],
      options: [...source.options],
      menuGroupLinks: [...source.menuGroupLinks],
      menuOptionLinks: [...source.menuOptionLinks],
      stockItems: [...source.stockItems],
      stockSchemaAvailable: source.stockSchemaAvailable,
      outlet: source.outlet,
    );
  }

  static const _reservedSlugs = {
    'all',
    'new',
    'edit',
    'owner',
    'kasir',
    'menu',
    'customize',
    'admin',
    'api',
    'login',
  };

  String _uniqueSlug({
    required String name,
    required String fallback,
    required Iterable<String> existing,
    Set<String> protected = const {},
    bool protectToppingPrefix = false,
    bool protectLevelSlug = false,
  }) {
    var base = generatedOwnerSlugBase(name, fallback: fallback);
    if (protectToppingPrefix && base.startsWith('topping-')) {
      base = 'grup-$base';
    }
    final taken = existing.map((slug) => slug.toLowerCase()).toSet();
    bool unavailable(String candidate) =>
        taken.contains(candidate) ||
        _reservedSlugs.contains(candidate) ||
        protected.contains(candidate) ||
        (protectLevelSlug && RegExp(r'^level-[0-9]+$').hasMatch(candidate));

    var suffix = 1;
    while (true) {
      final suffixText = suffix == 1 ? '' : '-$suffix';
      final maxBaseLength = 80 - suffixText.length;
      var trimmedBase = base;
      if (trimmedBase.length > maxBaseLength) {
        trimmedBase = trimmedBase
            .substring(0, maxBaseLength)
            .replaceAll(RegExp(r'-+$'), '');
      }
      final candidate = '$trimmedBase$suffixText';
      if (!unavailable(candidate)) return candidate;
      suffix++;
    }
  }

  int _nextSortOrder(Iterable<int> existing) {
    var maximum = 0;
    var hasExisting = false;
    for (final value in existing) {
      if (!hasExisting || value > maximum) maximum = value;
      hasExisting = true;
    }
    return hasExisting ? maximum + 10 : 10;
  }

  @override
  Future<OwnerSnapshot> fetchSnapshot() async => snapshot;

  @override
  Future<String> saveCategory(OwnerCategoryInput input) async {
    actions.add('saveCategory');
    savedCategory = input;
    final id = input.id ?? 'cat-new-${_nextId++}';
    final existing = snapshot.categoryById(id);
    final category = OwnerCategory(
      id: id,
      // Server membuat slug sekali; rename tidak mengubahnya.
      slug:
          existing?.slug ??
          _uniqueSlug(
            name: input.name,
            fallback: 'kategori',
            existing: snapshot.categories.map((item) => item.slug),
            protected: const {'seblak', 'makanan', 'cemilan', 'minuman'},
          ),
      name: input.name.trim(),
      sortOrder:
          existing?.sortOrder ??
          _nextSortOrder(snapshot.categories.map((item) => item.sortOrder)),
      isActive: input.isActive,
    );
    if (existing == null) {
      snapshot.categories.add(category);
    } else {
      snapshot.categories[snapshot.categories.indexOf(existing)] = category;
    }
    return id;
  }

  @override
  Future<void> setCategoryActive(String id, bool isActive) async {
    actions.add('setCategoryActive:$id:$isActive');
  }

  @override
  Future<void> reorderCategories(List<String> orderedIds) async {
    actions.add('reorderCategories:${orderedIds.join(',')}');
    for (var index = 0; index < orderedIds.length; index++) {
      final existing = snapshot.categoryById(orderedIds[index]);
      if (existing == null) continue;
      snapshot.categories[snapshot.categories.indexOf(
        existing,
      )] = OwnerCategory(
        id: existing.id,
        slug: existing.slug,
        name: existing.name,
        sortOrder: (index + 1) * 10,
        isActive: existing.isActive,
      );
    }
  }

  @override
  Future<void> deleteCategory(String id) async {
    actions.add('deleteCategory:$id');
  }

  @override
  Future<String> saveMenu(
    OwnerMenuInput input, {
    required Set<String> groupIds,
    required Set<String> optionIds,
  }) async {
    actions.add('saveMenu');
    savedMenu = input;
    savedMenuGroupIds = {...groupIds};
    savedMenuOptionIds = {...optionIds};
    final id = input.id ?? 'menu-new-${_nextId++}';
    final existing = snapshot.menuById(id);
    if (input.id != null && existing == null) throw const NotFound();

    String? uploadedPath;
    String? finalImageUrl;
    final draft = input.imageDraft;
    if (draft != null) {
      OwnerMenuImageDraft.validated(draft.bytes);
      if (failNextMenuImageUpload) {
        failNextMenuImageUpload = false;
        throw const NetworkFailure();
      }
      uploadedPath =
          'menus/00000000-0000-4000-8000-${(_nextImageId++).toString().padLeft(12, '0')}.${draft.extension}';
      uploadedMenuImagePaths.add(uploadedPath);
      finalImageUrl =
          'https://storage.example.test/storage/v1/object/public/'
          '$ownerMenuImageBucket/$uploadedPath';
    } else if (input.removeImage) {
      finalImageUrl = null;
    } else {
      finalImageUrl = existing?.imageUrl;
    }

    if (failNextSaveMenu) {
      failNextSaveMenu = false;
      if (uploadedPath != null) {
        deletedMenuImagePaths.add(uploadedPath);
      }
      throw const NetworkFailure();
    }

    final menu = OwnerMenu(
      id: id,
      slug:
          existing?.slug ??
          _uniqueSlug(
            name: input.name,
            fallback: 'menu',
            existing: snapshot.menus.map((item) => item.slug),
            protected: const {
              'seblak-prasmanan-komplit',
              'seblak-prasmanan',
              'seblak-komplit',
            },
          ),
      name: input.name.trim(),
      description: input.description.trim(),
      categoryId: input.categoryId,
      basePrice: input.basePrice,
      compareAtPrice: input.compareAtPrice,
      imageUrl: finalImageUrl,
      badge: input.badge,
      cookTimeMinutes: input.cookTimeMinutes,
      isAvailable: input.isAvailable,
      isFeatured: input.isFeatured,
      trackStock: input.trackStock ?? existing?.trackStock ?? false,
      stockQuantity: input.stockQuantity ?? existing?.stockQuantity ?? 0,
      stockLowThreshold:
          input.stockLowThreshold ?? existing?.stockLowThreshold ?? 5,
      sortOrder: existing != null && existing.categoryId == input.categoryId
          ? existing.sortOrder
          : _nextSortOrder(
              snapshot.menus
                  .where(
                    (item) =>
                        item.categoryId == input.categoryId &&
                        item.id != input.id,
                  )
                  .map((item) => item.sortOrder),
            ),
    );
    if (existing == null) {
      snapshot.menus.add(menu);
    } else {
      snapshot.menus[snapshot.menus.indexOf(existing)] = menu;
    }
    if (draft != null || input.removeImage) {
      final oldPath = ownerMenuImagePathFromUrl(existing?.imageUrl);
      if (oldPath != null && oldPath != uploadedPath) {
        deletedMenuImagePaths.add(oldPath);
      }
    }
    snapshot.menuGroupLinks.removeWhere((link) => link.menuId == id);
    snapshot.menuGroupLinks.addAll([
      for (final groupId in groupIds)
        OwnerMenuGroupLink(menuId: id, groupId: groupId, sortOrder: 0),
    ]);
    snapshot.menuOptionLinks.removeWhere((link) => link.menuId == id);
    snapshot.menuOptionLinks.addAll([
      for (final optionId in optionIds)
        OwnerMenuOptionLink(menuId: id, optionId: optionId, sortOrder: 0),
    ]);
    return id;
  }

  @override
  Future<void> setMenuAvailable(String id, bool isAvailable) async {
    actions.add('setMenuAvailable:$id:$isAvailable');
  }

  @override
  Future<void> setMenuFeatured(String id, bool isFeatured) async {
    actions.add('setMenuFeatured:$id:$isFeatured');
  }

  @override
  Future<void> reorderMenus(List<String> orderedIds) async {
    actions.add('reorderMenus:${orderedIds.join(',')}');
    for (var index = 0; index < orderedIds.length; index++) {
      final existing = snapshot.menuById(orderedIds[index]);
      if (existing == null) continue;
      snapshot.menus[snapshot.menus.indexOf(existing)] = OwnerMenu(
        id: existing.id,
        slug: existing.slug,
        name: existing.name,
        description: existing.description,
        categoryId: existing.categoryId,
        basePrice: existing.basePrice,
        compareAtPrice: existing.compareAtPrice,
        imageUrl: existing.imageUrl,
        badge: existing.badge,
        cookTimeMinutes: existing.cookTimeMinutes,
        isAvailable: existing.isAvailable,
        isFeatured: existing.isFeatured,
        trackStock: existing.trackStock,
        stockQuantity: existing.stockQuantity,
        stockLowThreshold: existing.stockLowThreshold,
        sortOrder: (index + 1) * 10,
      );
    }
  }

  @override
  Future<String> saveOptionGroup(OwnerOptionGroupInput input) async {
    actions.add('saveOptionGroup');
    savedGroup = input;
    final id = input.id ?? 'group-new-${_nextId++}';
    final existing = snapshot.groupById(id);
    final group = OwnerOptionGroup(
      id: id,
      slug:
          existing?.slug ??
          _uniqueSlug(
            name: input.name,
            fallback: 'grup-opsi',
            existing: snapshot.groups.map((item) => item.slug),
            protected: const {'kuah', 'level-pedas', 'suhu', 'topping'},
            protectToppingPrefix: true,
          ),
      name: input.name.trim(),
      type: input.type,
      isRequired: input.isRequired,
      minSelect: input.minSelect,
      maxSelect: input.maxSelect,
      sortOrder:
          existing?.sortOrder ??
          _nextSortOrder(snapshot.groups.map((item) => item.sortOrder)),
    );
    if (existing == null) {
      snapshot.groups.add(group);
    } else {
      snapshot.groups[snapshot.groups.indexOf(existing)] = group;
    }
    return id;
  }

  @override
  Future<void> reorderOptionGroups(List<String> orderedIds) async {
    actions.add('reorderOptionGroups:${orderedIds.join(',')}');
    for (var index = 0; index < orderedIds.length; index++) {
      final existing = snapshot.groupById(orderedIds[index]);
      if (existing == null) continue;
      snapshot.groups[snapshot.groups.indexOf(existing)] = OwnerOptionGroup(
        id: existing.id,
        slug: existing.slug,
        name: existing.name,
        type: existing.type,
        isRequired: existing.isRequired,
        minSelect: existing.minSelect,
        maxSelect: existing.maxSelect,
        sortOrder: (index + 1) * 10,
      );
    }
  }

  @override
  Future<void> deleteOptionGroup(String id) async {
    actions.add('deleteOptionGroup:$id');
  }

  @override
  Future<String> saveOption(OwnerOptionInput input) async {
    actions.add('saveOption');
    savedOption = input;
    final id = input.id ?? 'option-new-${_nextId++}';
    OwnerOption? existing;
    for (final option in snapshot.options) {
      if (option.id == id) existing = option;
    }
    final parentGroup = snapshot.groupById(input.groupId);
    var stockItemId = input.updateStockLink
        ? input.stockItemId
        : existing?.stockItemId;
    if (input.createStockItem) {
      stockItemId = await saveToppingStock(
        OwnerStockInput(
          name: input.stockName ?? input.name,
          trackStock: input.trackStock ?? false,
          quantity: input.stockQuantity ?? 0,
          lowThreshold: input.stockLowThreshold ?? 5,
        ),
      );
    } else if (stockItemId != null && input.trackStock != null) {
      final stock = snapshot.stockItemById(stockItemId);
      if (stock != null) {
        await saveToppingStock(
          OwnerStockInput(
            id: stock.id,
            name: input.stockName ?? stock.name,
            trackStock: input.trackStock!,
            quantity: input.stockQuantity ?? stock.quantity,
            lowThreshold: input.stockLowThreshold ?? stock.lowThreshold,
            expectedQuantity: input.expectedStockQuantity,
          ),
        );
      }
    }
    final option = OwnerOption(
      id: id,
      groupId: input.groupId,
      slug:
          existing?.slug ??
          _uniqueSlug(
            name: input.name,
            fallback: 'opsi',
            existing: snapshot.options
                .where((item) => item.groupId == input.groupId)
                .map((item) => item.slug),
            protectLevelSlug: parentGroup?.slug != 'level-pedas',
          ),
      name: input.name.trim(),
      description: input.description.trim(),
      priceDelta: input.priceDelta,
      iconKey: input.iconKey,
      isRecommended: input.isRecommended,
      maxQty: input.maxQty,
      sortOrder:
          existing?.sortOrder ??
          _nextSortOrder(
            snapshot.options
                .where((item) => item.groupId == input.groupId)
                .map((item) => item.sortOrder),
          ),
      isActive: input.isActive,
      tag: input.tag,
      stockItemId: stockItemId,
    );
    if (existing == null) {
      snapshot.options.add(option);
    } else {
      snapshot.options[snapshot.options.indexOf(existing)] = option;
    }
    return id;
  }

  @override
  Future<void> setOptionActive(String id, bool isActive) async {
    actions.add('setOptionActive:$id:$isActive');
  }

  @override
  Future<void> reorderOptions(List<String> orderedIds) async {
    actions.add('reorderOptions:${orderedIds.join(',')}');
    for (var index = 0; index < orderedIds.length; index++) {
      OwnerOption? existing;
      for (final option in snapshot.options) {
        if (option.id == orderedIds[index]) existing = option;
      }
      if (existing == null) continue;
      snapshot.options[snapshot.options.indexOf(existing)] = OwnerOption(
        id: existing.id,
        groupId: existing.groupId,
        slug: existing.slug,
        name: existing.name,
        description: existing.description,
        priceDelta: existing.priceDelta,
        iconKey: existing.iconKey,
        isRecommended: existing.isRecommended,
        maxQty: existing.maxQty,
        sortOrder: (index + 1) * 10,
        isActive: existing.isActive,
        tag: existing.tag,
        stockItemId: existing.stockItemId,
      );
    }
  }

  @override
  Future<void> deleteOption(String id) async {
    actions.add('deleteOption:$id');
  }

  @override
  Future<void> adjustMenuStock(String id, int delta) async {
    actions.add('adjustMenuStock:$id:$delta');
    final menu = snapshot.menuById(id);
    if (menu == null || !menu.trackStock || menu.stockQuantity + delta < 0) {
      throw const ValidationFailed();
    }
    snapshot.menus[snapshot.menus.indexOf(menu)] = OwnerMenu(
      id: menu.id,
      slug: menu.slug,
      name: menu.name,
      description: menu.description,
      categoryId: menu.categoryId,
      basePrice: menu.basePrice,
      compareAtPrice: menu.compareAtPrice,
      imageUrl: menu.imageUrl,
      badge: menu.badge,
      cookTimeMinutes: menu.cookTimeMinutes,
      isAvailable: menu.isAvailable,
      isFeatured: menu.isFeatured,
      trackStock: menu.trackStock,
      stockQuantity: menu.stockQuantity + delta,
      stockLowThreshold: menu.stockLowThreshold,
      sortOrder: menu.sortOrder,
    );
  }

  @override
  Future<void> adjustToppingStock(String id, int delta) async {
    actions.add('adjustToppingStock:$id:$delta');
    final item = snapshot.stockItemById(id);
    if (item == null || !item.trackStock || item.quantity + delta < 0) {
      throw const ValidationFailed();
    }
    snapshot.stockItems[snapshot.stockItems.indexOf(item)] = OwnerStockItem(
      id: item.id,
      name: item.name,
      trackStock: item.trackStock,
      quantity: item.quantity + delta,
      lowThreshold: item.lowThreshold,
    );
  }

  @override
  Future<String> saveToppingStock(OwnerStockInput input) async {
    actions.add('saveToppingStock');
    final id = input.id ?? 'stock-new-${_nextId++}';
    final existing = snapshot.stockItemById(id);
    if (input.expectedQuantity != null &&
        existing != null &&
        existing.quantity != input.expectedQuantity) {
      throw const ConcurrentDataConflict();
    }
    final item = OwnerStockItem(
      id: id,
      name: input.name.trim(),
      trackStock: input.trackStock,
      quantity: input.quantity,
      lowThreshold: input.lowThreshold,
    );
    if (existing == null) {
      snapshot.stockItems.add(item);
    } else {
      snapshot.stockItems[snapshot.stockItems.indexOf(existing)] = item;
    }
    return id;
  }

  @override
  Future<void> saveMenuStock({
    required String menuId,
    required bool trackStock,
    required int quantity,
    required int lowThreshold,
    int? expectedQuantity,
  }) async {
    actions.add('saveMenuStock:$menuId');
    final menu = snapshot.menuById(menuId);
    if (menu == null) throw const NotFound();
    if (expectedQuantity != null && menu.stockQuantity != expectedQuantity) {
      throw const ConcurrentDataConflict();
    }
    snapshot.menus[snapshot.menus.indexOf(menu)] = OwnerMenu(
      id: menu.id,
      slug: menu.slug,
      name: menu.name,
      description: menu.description,
      categoryId: menu.categoryId,
      basePrice: menu.basePrice,
      compareAtPrice: menu.compareAtPrice,
      imageUrl: menu.imageUrl,
      badge: menu.badge,
      cookTimeMinutes: menu.cookTimeMinutes,
      isAvailable: menu.isAvailable,
      isFeatured: menu.isFeatured,
      trackStock: trackStock,
      stockQuantity: quantity,
      stockLowThreshold: lowThreshold,
      sortOrder: menu.sortOrder,
    );
  }

  @override
  Future<void> updateOutlet(OwnerOutletInput input) async {
    actions.add('updateOutlet');
    savedOutlet = input;
  }
}
