/// Opsi katalog yang sudah ditautkan ke satu menu.
///
/// Harga memakai override menu bila ada; nama/deskripsi override hanya dipakai
/// layar yang memang menampilkan versi per menu.
class CatalogOption {
  const CatalogOption({
    required this.id,
    required this.groupId,
    required this.groupSlug,
    required this.groupName,
    required this.groupType,
    required this.groupSortOrder,
    required this.slug,
    required this.name,
    required this.description,
    required this.priceDelta,
    required this.isRecommended,
    required this.maxQty,
    required this.sortOrder,
    required this.isActive,
    this.tag,
    this.iconKey,
    this.nameOverride,
    this.descriptionOverride,
    this.priceDeltaOverride,
  });

  final String id;
  final String groupId;
  final String groupSlug;
  final String groupName;
  final String groupType;
  final int groupSortOrder;
  final String slug;
  final String name;
  final String description;
  final int priceDelta;
  final bool isRecommended;
  final int maxQty;
  final int sortOrder;
  final bool isActive;
  final String? tag;
  final String? iconKey;
  final String? nameOverride;
  final String? descriptionOverride;
  final int? priceDeltaOverride;

  int get effectivePrice => priceDeltaOverride ?? priceDelta;

  String get displayName => nameOverride ?? name;

  String get displayDescription => descriptionOverride ?? description;

  /// Level pedas dibaca dari slug `level-N`, bukan kolom baru.
  int? get spiceLevel {
    if (!slug.startsWith('level-')) return null;
    return int.tryParse(slug.substring('level-'.length));
  }
}
