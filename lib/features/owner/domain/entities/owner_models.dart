import '../../../outlet/domain/entities/outlet_hours.dart';
import 'owner_menu_image.dart';

export 'owner_menu_image.dart';

/// Model master katalog dan outlet untuk layar owner.
///
/// Berbeda dari katalog pelanggan, model ini membawa data nonaktif/habis dan
/// seluruh tautan agar owner bisa mengelolanya tanpa deploy.
class OwnerCategory {
  const OwnerCategory({
    required this.id,
    required this.slug,
    required this.name,
    required this.sortOrder,
    required this.isActive,
  });

  final String id;
  final String slug;
  final String name;
  final int sortOrder;
  final bool isActive;
}

class OwnerMenu {
  const OwnerMenu({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.basePrice,
    required this.isAvailable,
    required this.isFeatured,
    required this.sortOrder,
    this.compareAtPrice,
    this.imageUrl,
    this.badge,
    this.cookTimeMinutes,
    this.trackStock = false,
    this.stockQuantity = 0,
    this.stockLowThreshold = 5,
  });

  final String id;
  final String slug;
  final String name;
  final String description;
  final String categoryId;
  final int basePrice;
  final int? compareAtPrice;
  final String? imageUrl;
  final String? badge;
  final int? cookTimeMinutes;
  final bool isAvailable;
  final bool isFeatured;
  final int sortOrder;
  final bool trackStock;
  final int stockQuantity;
  final int stockLowThreshold;

  bool get isStockOut => trackStock && stockQuantity <= 0;
  bool get isStockLow =>
      trackStock && stockQuantity > 0 && stockQuantity <= stockLowThreshold;
}

class OwnerOptionGroup {
  const OwnerOptionGroup({
    required this.id,
    required this.slug,
    required this.name,
    required this.type,
    required this.isRequired,
    required this.minSelect,
    required this.sortOrder,
    this.maxSelect,
  });

  final String id;
  final String slug;
  final String name;

  /// `single` atau `multi`.
  final String type;
  final bool isRequired;
  final int minSelect;
  final int? maxSelect;
  final int sortOrder;

  bool get isSingle => type == 'single';
}

class OwnerOption {
  const OwnerOption({
    required this.id,
    required this.groupId,
    required this.slug,
    required this.name,
    required this.description,
    required this.priceDelta,
    required this.isRecommended,
    required this.maxQty,
    required this.sortOrder,
    required this.isActive,
    this.iconKey,
    this.tag,
    this.stockItemId,
  });

  final String id;
  final String groupId;
  final String slug;
  final String name;
  final String description;
  final int priceDelta;
  final String? iconKey;
  final bool isRecommended;
  final int maxQty;
  final int sortOrder;
  final bool isActive;
  final String? tag;
  final String? stockItemId;
}

/// Entitas stok topping bersama. Banyak opsi dapat menunjuk id yang sama.
class OwnerStockItem {
  const OwnerStockItem({
    required this.id,
    required this.name,
    required this.trackStock,
    required this.quantity,
    required this.lowThreshold,
  });

  final String id;
  final String name;
  final bool trackStock;
  final int quantity;
  final int lowThreshold;

  bool get isOut => trackStock && quantity <= 0;
  bool get isLow => trackStock && quantity > 0 && quantity <= lowThreshold;
}

class OwnerMenuGroupLink {
  const OwnerMenuGroupLink({
    required this.menuId,
    required this.groupId,
    required this.sortOrder,
    this.isRequiredOverride,
    this.minSelectOverride,
    this.maxSelectOverride,
  });

  final String menuId;
  final String groupId;
  final int sortOrder;
  final bool? isRequiredOverride;
  final int? minSelectOverride;
  final int? maxSelectOverride;
}

class OwnerMenuOptionLink {
  const OwnerMenuOptionLink({
    required this.menuId,
    required this.optionId,
    required this.sortOrder,
    this.priceDeltaOverride,
    this.nameOverride,
    this.descriptionOverride,
  });

  final String menuId;
  final String optionId;
  final int sortOrder;
  final int? priceDeltaOverride;
  final String? nameOverride;
  final String? descriptionOverride;
}

class OwnerOutlet {
  const OwnerOutlet({
    required this.id,
    required this.name,
    required this.deliveryEnabled,
    required this.deliveryFeeFlat,
    required this.serviceFee,
    required this.isActive,
    required this.status,
    this.addressLine,
    this.phone,
    this.latitude,
    this.longitude,
    this.freeDeliveryMin,
    this.maxDeliveryKm,
  });

  final String id;
  final String name;
  final String? addressLine;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final bool deliveryEnabled;
  final int deliveryFeeFlat;
  final int serviceFee;
  final int? freeDeliveryMin;
  final double? maxDeliveryKm;
  final bool isActive;

  /// Jam operasional dan status server saat snapshot dimuat.
  ///
  /// [isActive] tetap penanda outlet aktif di sistem, bukan buka/tutup.
  final OutletStatus status;
}

class OwnerSnapshot {
  const OwnerSnapshot({
    required this.categories,
    required this.menus,
    required this.groups,
    required this.options,
    required this.menuGroupLinks,
    required this.menuOptionLinks,
    this.stockItems = const [],
    this.stockSchemaAvailable = true,
    this.outlet,
  });

  final List<OwnerCategory> categories;
  final List<OwnerMenu> menus;
  final List<OwnerOptionGroup> groups;
  final List<OwnerOption> options;
  final List<OwnerMenuGroupLink> menuGroupLinks;
  final List<OwnerMenuOptionLink> menuOptionLinks;
  final List<OwnerStockItem> stockItems;

  /// False sebelum migrasi stok diterapkan; UI stok menampilkan gerbang
  /// migrasi dan form katalog lama tetap bisa disimpan tanpa kolom stok.
  final bool stockSchemaAvailable;
  final OwnerOutlet? outlet;

  OwnerCategory? categoryById(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  OwnerMenu? menuById(String id) {
    for (final menu in menus) {
      if (menu.id == id) return menu;
    }
    return null;
  }

  OwnerStockItem? stockItemById(String? id) {
    if (id == null) return null;
    for (final item in stockItems) {
      if (item.id == id) return item;
    }
    return null;
  }

  OwnerOptionGroup? groupById(String id) {
    for (final group in groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  int menuCountForCategory(String categoryId) =>
      menus.where((menu) => menu.categoryId == categoryId).length;

  int optionCountForGroup(String groupId) =>
      options.where((option) => option.groupId == groupId).length;

  int get soldOutMenuCount => menus.where((menu) => !menu.isAvailable).length;
}

/// Draft kategori owner.
///
/// Urutan tampil sengaja bukan bagian draft: data baru masuk paling bawah
/// dan edit mempertahankan urutan existing. Pindah posisi hanya lewat
/// tombol naik/turun di kartu kategori.
class OwnerCategoryInput {
  const OwnerCategoryInput({
    this.id,
    required this.name,
    required this.isActive,
  });

  final String? id;
  final String name;
  final bool isActive;
}

/// Draft menu owner.
///
/// Urutan tampil sengaja bukan bagian draft: menu baru masuk paling bawah
/// dalam kategorinya, edit mempertahankan urutan, dan pindah kategori
/// masuk paling bawah kategori tujuan. Pindah posisi hanya lewat tombol
/// naik/turun di kartu menu.
class OwnerMenuInput {
  const OwnerMenuInput({
    this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.basePrice,
    required this.isAvailable,
    required this.isFeatured,
    this.compareAtPrice,
    this.imageUrl,
    this.imageDraft,
    this.removeImage = false,
    this.badge,
    this.cookTimeMinutes,
    this.trackStock,
    this.stockQuantity,
    this.stockLowThreshold,
    this.expectedStockQuantity,
  });

  final String? id;
  final String name;
  final String description;
  final String categoryId;
  final int basePrice;
  final int? compareAtPrice;

  /// URL foto existing. Form owner tidak lagi menerima URL manual; nilai
  /// ini hanya dipertahankan sampai owner mengganti atau menghapus foto.
  final String? imageUrl;

  /// Foto baru yang belum diupload. Repository menguploadnya saat simpan.
  final OwnerMenuImageDraft? imageDraft;

  /// Hapus foto existing saat simpan. Bila [imageDraft] ada, draft menang.
  final bool removeImage;
  final String? badge;
  final int? cookTimeMinutes;
  final bool isAvailable;
  final bool isFeatured;

  /// Null berarti form tidak mengubah stok, misalnya sebelum migrasi.
  final bool? trackStock;
  final int? stockQuantity;
  final int? stockLowThreshold;
  final int? expectedStockQuantity;
}

/// Draft grup opsi owner.
///
/// Urutan tampil sengaja bukan bagian draft: grup baru masuk paling bawah
/// dan edit mempertahankan urutan existing. Pindah posisi hanya lewat
/// tombol naik/turun di kartu grup.
class OwnerOptionGroupInput {
  const OwnerOptionGroupInput({
    this.id,
    required this.name,
    required this.type,
    required this.isRequired,
    required this.minSelect,
    this.maxSelect,
  });

  final String? id;
  final String name;
  final String type;
  final bool isRequired;
  final int minSelect;
  final int? maxSelect;
}

/// Draft item opsi owner.
///
/// Urutan tampil sengaja bukan bagian draft: opsi baru masuk paling bawah
/// dalam grupnya dan edit mempertahankan urutan existing. Pindah posisi
/// hanya lewat tombol naik/turun di kartu opsi.
class OwnerOptionInput {
  const OwnerOptionInput({
    this.id,
    required this.groupId,
    required this.name,
    required this.description,
    required this.priceDelta,
    required this.isRecommended,
    required this.maxQty,
    required this.isActive,
    this.iconKey,
    this.tag,
    this.stockItemId,
    this.updateStockLink = false,
    this.createStockItem = false,
    this.stockName,
    this.trackStock,
    this.stockQuantity,
    this.stockLowThreshold,
    this.expectedStockQuantity,
  });

  final String? id;
  final String groupId;
  final String name;
  final String description;
  final int priceDelta;
  final String? iconKey;
  final bool isRecommended;
  final int maxQty;
  final bool isActive;
  final String? tag;

  /// Tautan stok bersama. [updateStockLink] membedakan tidak mengubah
  /// tautan dari sengaja melepas tautan dengan [stockItemId] null.
  final String? stockItemId;
  final bool updateStockLink;
  final bool createStockItem;
  final String? stockName;
  final bool? trackStock;
  final int? stockQuantity;
  final int? stockLowThreshold;
  final int? expectedStockQuantity;
}

class OwnerStockInput {
  const OwnerStockInput({
    this.id,
    required this.name,
    required this.trackStock,
    required this.quantity,
    required this.lowThreshold,
    this.expectedQuantity,
  });

  final String? id;
  final String name;
  final bool trackStock;
  final int quantity;
  final int lowThreshold;
  final int? expectedQuantity;
}

class OwnerOutletInput {
  const OwnerOutletInput({
    required this.id,
    required this.name,
    required this.deliveryEnabled,
    required this.deliveryFeeFlat,
    required this.serviceFee,
    required this.openingTime,
    required this.closingTime,
    required this.temporarilyClosed,
    this.addressLine,
    this.phone,
    this.latitude,
    this.longitude,
    this.freeDeliveryMin,
    this.maxDeliveryKm,
  });

  final String id;
  final String name;
  final String? addressLine;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final bool deliveryEnabled;
  final int deliveryFeeFlat;
  final int serviceFee;
  final int? freeDeliveryMin;
  final double? maxDeliveryKm;
  final OutletClockTime openingTime;
  final OutletClockTime closingTime;
  final bool temporarilyClosed;
}

/// Nama katalog harus punya huruf/angka agar server bisa membuat slug
/// internal yang bermakna. Slug sendiri bukan input owner.
bool hasOwnerCatalogNameContent(String value) =>
    RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(value);

/// Cerminan kecil aturan slug server untuk fake repository/test.
///
/// UI owner tidak memakai fungsi ini; slug asli dibuat dan dikunci backend.
String generatedOwnerSlugBase(String name, {required String fallback}) {
  const replacements = {
    'ß': 'ss',
    'æ': 'ae',
    'œ': 'oe',
    'ø': 'o',
    'đ': 'd',
    'ð': 'd',
    'ł': 'l',
    'þ': 'th',
  };
  var normalized = name.trim().toLowerCase();
  replacements.forEach((from, to) {
    normalized = normalized.replaceAll(from, to);
  });
  normalized = normalized
      .replaceAll(RegExp(r'[àáâãäåāăąǎȁȃạảấầẩẫậắằẳẵặ]'), 'a')
      .replaceAll(RegExp(r'[çćĉċč]'), 'c')
      .replaceAll(RegExp(r'[ď]'), 'd')
      .replaceAll(RegExp(r'[èéêëēĕėęěȅȇẹẻẽếềểễệ]'), 'e')
      .replaceAll(RegExp(r'[ĝğġģ]'), 'g')
      .replaceAll(RegExp(r'[ĥħ]'), 'h')
      .replaceAll(RegExp(r'[ìíîïĩīĭįıǐȉȋịỉ]'), 'i')
      .replaceAll(RegExp(r'[ĵ]'), 'j')
      .replaceAll(RegExp(r'[ķ]'), 'k')
      .replaceAll(RegExp(r'[ĺļľŀ]'), 'l')
      .replaceAll(RegExp(r'[ñńņň]'), 'n')
      .replaceAll(RegExp(r'[òóôõöōŏőǒȍȏọỏốồổỗộớờởỡợ]'), 'o')
      .replaceAll(RegExp(r'[ŕŗř]'), 'r')
      .replaceAll(RegExp(r'[śŝşšș]'), 's')
      .replaceAll(RegExp(r'[ţťŧț]'), 't')
      .replaceAll(RegExp(r'[ùúûüũūŭůűųǔȕȗụủứừửữự]'), 'u')
      .replaceAll(RegExp(r'[ýÿŷ]'), 'y')
      .replaceAll(RegExp(r'[źżž]'), 'z')
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (normalized.isEmpty) normalized = fallback;
  if (normalized.length > 80) {
    normalized = normalized.substring(0, 80).replaceAll(RegExp(r'-+$'), '');
    final lastHyphen = normalized.lastIndexOf('-');
    if (lastHyphen >= 40) normalized = normalized.substring(0, lastHyphen);
  }
  return normalized;
}
