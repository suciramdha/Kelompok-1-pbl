import '../entities/owner_models.dart';

abstract interface class OwnerRepository {
  Future<OwnerSnapshot> fetchSnapshot();

  Future<String> saveCategory(OwnerCategoryInput input);
  Future<void> setCategoryActive(String id, bool isActive);
  Future<void> reorderCategories(List<String> orderedIds);
  Future<void> deleteCategory(String id);

  /// Menyimpan menu lalu menyelaraskan tautan grup/opsi.
  ///
  /// Override tautan yang sudah ada dipertahankan. Bila menu tersimpan tetapi
  /// tautan gagal, repository melempar `OwnerPartialSaveFailure`.
  Future<String> saveMenu(
    OwnerMenuInput input, {
    required Set<String> groupIds,
    required Set<String> optionIds,
  });
  Future<void> setMenuAvailable(String id, bool isAvailable);
  Future<void> setMenuFeatured(String id, bool isFeatured);

  /// Menormalkan urutan menu dalam satu kategori mengikuti [orderedIds].
  Future<void> reorderMenus(List<String> orderedIds);

  Future<String> saveOptionGroup(OwnerOptionGroupInput input);
  Future<void> reorderOptionGroups(List<String> orderedIds);
  Future<void> deleteOptionGroup(String id);

  Future<String> saveOption(OwnerOptionInput input);
  Future<void> setOptionActive(String id, bool isActive);
  Future<void> reorderOptions(List<String> orderedIds);
  Future<void> deleteOption(String id);

  Future<void> adjustMenuStock(String id, int delta);
  Future<void> adjustToppingStock(String id, int delta);
  Future<String> saveToppingStock(OwnerStockInput input);
  Future<void> saveMenuStock({
    required String menuId,
    required bool trackStock,
    required int quantity,
    required int lowThreshold,
    int? expectedQuantity,
  });

  Future<void> updateOutlet(OwnerOutletInput input);
}
