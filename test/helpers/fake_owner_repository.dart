// MOCK ONLY — fixture test; bukan sumber data aplikasi.
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order_item.dart';
import 'package:lokuak/features/owner/domain/entities/owner_models.dart';
import 'package:lokuak/features/owner/domain/repositories/owner_repository.dart';

OwnerSnapshot fakeOwnerSnapshot() {
  return const OwnerSnapshot(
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
    : snapshot = snapshot ?? fakeOwnerSnapshot();

  OwnerSnapshot snapshot;
  final List<String> actions = [];
  OwnerMenuInput? savedMenu;
  Set<String>? savedMenuGroupIds;
  Set<String>? savedMenuOptionIds;
  OwnerCategoryInput? savedCategory;
  OwnerOptionGroupInput? savedGroup;
  OwnerOptionInput? savedOption;
  OwnerOutletInput? savedOutlet;

  @override
  Future<OwnerSnapshot> fetchSnapshot() async => snapshot;

  @override
  Future<String> saveCategory(OwnerCategoryInput input) async {
    actions.add('saveCategory');
    savedCategory = input;
    return input.id ?? 'cat-new';
  }

  @override
  Future<void> setCategoryActive(String id, bool isActive) async {
    actions.add('setCategoryActive:$id:$isActive');
  }

  @override
  Future<void> reorderCategories(List<String> orderedIds) async {
    actions.add('reorderCategories:${orderedIds.join(',')}');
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
    return input.id ?? 'menu-new';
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
  Future<String> saveOptionGroup(OwnerOptionGroupInput input) async {
    actions.add('saveOptionGroup');
    savedGroup = input;
    return input.id ?? 'group-new';
  }

  @override
  Future<void> reorderOptionGroups(List<String> orderedIds) async {
    actions.add('reorderOptionGroups:${orderedIds.join(',')}');
  }

  @override
  Future<void> deleteOptionGroup(String id) async {
    actions.add('deleteOptionGroup:$id');
  }

  @override
  Future<String> saveOption(OwnerOptionInput input) async {
    actions.add('saveOption');
    savedOption = input;
    return input.id ?? 'option-new';
  }

  @override
  Future<void> setOptionActive(String id, bool isActive) async {
    actions.add('setOptionActive:$id:$isActive');
  }

  @override
  Future<void> reorderOptions(List<String> orderedIds) async {
    actions.add('reorderOptions:${orderedIds.join(',')}');
  }

  @override
  Future<void> deleteOption(String id) async {
    actions.add('deleteOption:$id');
  }

  @override
  Future<void> updateOutlet(OwnerOutletInput input) async {
    actions.add('updateOutlet');
    savedOutlet = input;
  }
}
