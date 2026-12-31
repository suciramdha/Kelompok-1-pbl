import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/ui/app_network_image.dart';
import '../../../../core/utils/rupiah.dart';
import '../../domain/entities/owner_models.dart';
import '../providers/owner_providers.dart';
import '../widgets/owner_widgets.dart';

/// Lebar panel popup aksi titik tiga daftar Menu.
const double _ownerMenuActionWidth = 240;

enum _MenuStatusFilter { all, available, soldOut, featured }

enum _MenuSort { display, name, priceLow, priceHigh }

class OwnerMenuPage extends ConsumerStatefulWidget {
  const OwnerMenuPage({super.key, this.initialStatus});

  final String? initialStatus;

  @override
  ConsumerState<OwnerMenuPage> createState() => _OwnerMenuPageState();
}

class _OwnerMenuPageState extends ConsumerState<OwnerMenuPage> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _categoryId;
  late _MenuStatusFilter _status;
  _MenuSort _sort = _MenuSort.display;
  final _busyIds = <String>{};

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus == 'soldout'
        ? _MenuStatusFilter.soldOut
        : _MenuStatusFilter.all;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleAvailable(OwnerMenu menu) async {
    if (_busyIds.contains(menu.id)) return;
    setState(() => _busyIds.add(menu.id));
    try {
      await ref
          .read(ownerRepositoryProvider)
          .setMenuAvailable(menu.id, !menu.isAvailable);
      invalidateOwnerData(ref);
      if (!mounted) return;
      showOwnerMessage(
        context,
        menu.isAvailable
            ? '${menu.name} ditandai habis.'
            : '${menu.name} tersedia lagi.',
      );
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _busyIds.remove(menu.id));
    }
  }

  Future<void> _toggleFeatured(OwnerMenu menu) async {
    if (_busyIds.contains(menu.id)) return;
    setState(() => _busyIds.add(menu.id));
    try {
      await ref
          .read(ownerRepositoryProvider)
          .setMenuFeatured(menu.id, !menu.isFeatured);
      invalidateOwnerData(ref);
      if (!mounted) return;
      showOwnerMessage(
        context,
        menu.isFeatured
            ? '${menu.name} bukan unggulan lagi.'
            : '${menu.name} jadi menu unggulan.',
      );
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _busyIds.remove(menu.id));
    }
  }

  List<OwnerMenu> _categoryMenus(OwnerSnapshot snapshot, String categoryId) {
    return snapshot.menus
        .where((menu) => menu.categoryId == categoryId)
        .toList()
      ..sort((a, b) {
        final bySort = a.sortOrder.compareTo(b.sortOrder);
        return bySort != 0 ? bySort : a.name.compareTo(b.name);
      });
  }

  Future<void> _moveMenu(
    OwnerSnapshot snapshot,
    OwnerMenu menu,
    int delta,
  ) async {
    // Tetangga selalu dari kategori penuh, bukan hasil search/filter.
    final ordered = _categoryMenus(snapshot, menu.categoryId);
    final index = ordered.indexWhere((item) => item.id == menu.id);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= ordered.length) return;
    final neighbor = ordered[target];
    if (_busyIds.contains(menu.id) || _busyIds.contains(neighbor.id)) return;

    final moved = ordered.removeAt(index);
    ordered.insert(target, moved);
    setState(() {
      _sort = _MenuSort.display;
      _busyIds.addAll([menu.id, neighbor.id]);
    });
    try {
      await ref.read(ownerRepositoryProvider).reorderMenus([
        for (final item in ordered) item.id,
      ]);
      invalidateOwnerData(ref);
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) {
        setState(() => _busyIds.removeAll([menu.id, neighbor.id]));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(ownerSnapshotProvider);
    return OwnerShell(
      section: OwnerSection.menu,
      child: OwnerAsyncBody<OwnerSnapshot>(
        value: snapshotAsync,
        loadingLabel: 'Memuat menu owner…',
        errorTitle: 'Menu gagal dimuat',
        onRetry: () => ref.invalidate(ownerSnapshotProvider),
        builder: (snapshot) {
          final query = _query.trim().toLowerCase();
          final menus =
              snapshot.menus.where((menu) {
                final matchesQuery =
                    query.isEmpty || menu.name.toLowerCase().contains(query);
                final matchesCategory =
                    _categoryId == null || menu.categoryId == _categoryId;
                final matchesStatus = switch (_status) {
                  _MenuStatusFilter.all => true,
                  _MenuStatusFilter.available => menu.isAvailable,
                  _MenuStatusFilter.soldOut => !menu.isAvailable,
                  _MenuStatusFilter.featured => menu.isFeatured,
                };
                return matchesQuery && matchesCategory && matchesStatus;
              }).toList()..sort((a, b) {
                return switch (_sort) {
                  _MenuSort.display => () {
                    final categoryA =
                        snapshot.categoryById(a.categoryId)?.sortOrder ?? 0;
                    final categoryB =
                        snapshot.categoryById(b.categoryId)?.sortOrder ?? 0;
                    final byCategory = categoryA.compareTo(categoryB);
                    if (byCategory != 0) return byCategory;
                    final bySort = a.sortOrder.compareTo(b.sortOrder);
                    return bySort != 0 ? bySort : a.name.compareTo(b.name);
                  }(),
                  _MenuSort.name => a.name.compareTo(b.name),
                  _MenuSort.priceLow => a.basePrice.compareTo(b.basePrice),
                  _MenuSort.priceHigh => b.basePrice.compareTo(a.basePrice),
                };
              });

          return OwnerScrollBody(
            onRefresh: () async {
              ref.invalidate(ownerSnapshotProvider);
              await ref.read(ownerSnapshotProvider.future);
            },
            children: [
              OwnerStatGrid(
                stats: [
                  OwnerStat(
                    label: 'Total menu',
                    value: '${snapshot.menus.length}',
                    icon: Icons.restaurant_menu_rounded,
                  ),
                  OwnerStat(
                    label: 'Tersedia',
                    value:
                        '${snapshot.menus.where((m) => m.isAvailable).length}',
                    icon: Icons.check_circle_rounded,
                  ),
                  OwnerStat(
                    label: 'Habis',
                    value: '${snapshot.soldOutMenuCount}',
                    icon: Icons.remove_shopping_cart_rounded,
                  ),
                  OwnerStat(
                    label: 'Unggulan',
                    value:
                        '${snapshot.menus.where((m) => m.isFeatured).length}',
                    icon: Icons.star_rounded,
                  ),
                ],
              ),
              SizedBox(height: context.spacing.lg),
              OwnerSectionTitle(
                title: 'Daftar menu',
                subtitle: 'Tandai habis tanpa menghapus menu dari katalog.',
                action: AppButton(
                  label: 'Tambah Menu',
                  icon: Icons.add_rounded,
                  onPressed: () => context.push(AppRoutes.ownerMenuNew),
                ),
              ),
              SizedBox(height: context.spacing.md),
              OwnerSearchField(
                controller: _searchController,
                hint: 'Cari nama menu',
                onChanged: (value) => setState(() => _query = value),
              ),
              SizedBox(height: context.spacing.md),
              OwnerChoiceChips<_MenuStatusFilter>(
                values: _MenuStatusFilter.values,
                selected: _status,
                labelFor: (value) => switch (value) {
                  _MenuStatusFilter.all => 'Semua',
                  _MenuStatusFilter.available => 'Tersedia',
                  _MenuStatusFilter.soldOut => 'Habis',
                  _MenuStatusFilter.featured => 'Unggulan',
                },
                onSelected: (value) => setState(() => _status = value),
              ),
              SizedBox(height: context.spacing.md),
              OwnerTwoColumnFields(
                first: OwnerDropdownField<String?>(
                  label: 'Kategori',
                  value: _categoryId,
                  items: [null, ...snapshot.categories.map((c) => c.id)],
                  labelFor: (id) => id == null
                      ? 'Semua kategori'
                      : snapshot.categoryById(id)?.name ?? 'Kategori',
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
                second: OwnerDropdownField<_MenuSort>(
                  label: 'Urutan',
                  value: _sort,
                  items: _MenuSort.values,
                  labelFor: (value) => switch (value) {
                    _MenuSort.display => 'Urutan menu',
                    _MenuSort.name => 'Nama A–Z',
                    _MenuSort.priceLow => 'Harga terendah',
                    _MenuSort.priceHigh => 'Harga tertinggi',
                  },
                  onChanged: (value) {
                    if (value != null) setState(() => _sort = value);
                  },
                ),
              ),
              SizedBox(height: context.spacing.lg),
              if (menus.isEmpty)
                OwnerEmptyCard(
                  icon: Icons.restaurant_menu_rounded,
                  title: 'Tidak ada menu yang cocok',
                  message: snapshot.menus.isEmpty
                      ? 'Tambahkan menu pertama agar pelanggan bisa memesan.'
                      : 'Coba ubah pencarian atau filter.',
                  actionLabel: snapshot.menus.isEmpty ? 'Tambah Menu' : null,
                  onAction: snapshot.menus.isEmpty
                      ? () => context.push(AppRoutes.ownerMenuNew)
                      : null,
                )
              else
                for (final menu in menus) ...[
                  Builder(
                    builder: (context) {
                      final categoryMenus = _categoryMenus(
                        snapshot,
                        menu.categoryId,
                      );
                      final index = categoryMenus.indexWhere(
                        (item) => item.id == menu.id,
                      );
                      final busy = _busyIds.contains(menu.id);
                      final neighborBusy =
                          (index > 0 &&
                              _busyIds.contains(categoryMenus[index - 1].id)) ||
                          (index >= 0 &&
                              index < categoryMenus.length - 1 &&
                              _busyIds.contains(categoryMenus[index + 1].id));
                      return _OwnerMenuRow(
                        menu: menu,
                        categoryName:
                            snapshot.categoryById(menu.categoryId)?.name ??
                            'Tanpa kategori',
                        busy: busy,
                        canMoveUp: index > 0 && !busy && !neighborBusy,
                        canMoveDown:
                            index >= 0 &&
                            index < categoryMenus.length - 1 &&
                            !busy &&
                            !neighborBusy,
                        onEdit: () =>
                            context.push(AppRoutes.ownerMenuEditPath(menu.id)),
                        onToggleAvailable: () => _toggleAvailable(menu),
                        onToggleFeatured: () => _toggleFeatured(menu),
                        onMoveUp: () => _moveMenu(snapshot, menu, -1),
                        onMoveDown: () => _moveMenu(snapshot, menu, 1),
                      );
                    },
                  ),
                  SizedBox(height: context.spacing.md),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _OwnerMenuRow extends StatelessWidget {
  const _OwnerMenuRow({
    required this.menu,
    required this.categoryName,
    required this.busy,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onEdit,
    required this.onToggleAvailable,
    required this.onToggleFeatured,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final OwnerMenu menu;
  final String categoryName;
  final bool busy;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onEdit;
  final VoidCallback onToggleAvailable;
  final VoidCallback onToggleFeatured;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final imageUrl = menu.imageUrl?.trim();
    return OwnerCard(
      padding: EdgeInsets.all(spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: context.radius.mdRadius,
                child: imageUrl == null || imageUrl.isEmpty
                    ? Container(
                        width: 64,
                        height: 64,
                        color: OwnerPalette.surfaceMuted,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.restaurant_rounded,
                          color: OwnerPalette.chiliDark,
                        ),
                      )
                    : AppNetworkImage(url: imageUrl, width: 64, height: 64),
              ),
              SizedBox(width: spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      menu.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: spacing.sm),
                    Wrap(
                      spacing: spacing.sm,
                      runSpacing: spacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OwnerBadge(
                          label: menu.isAvailable ? 'Tersedia' : 'Habis',
                          tone: menu.isAvailable
                              ? OwnerBadgeTone.success
                              : OwnerBadgeTone.danger,
                        ),
                        if (menu.isFeatured)
                          const OwnerBadge(
                            label: 'Unggulan',
                            tone: OwnerBadgeTone.brand,
                          ),
                        if (menu.trackStock)
                          OwnerBadge(
                            label: menu.isStockOut
                                ? 'Stok porsi habis'
                                : 'Stok porsi sisa ${menu.stockQuantity}',
                            tone: menu.isStockOut
                                ? OwnerBadgeTone.danger
                                : menu.isStockLow
                                ? OwnerBadgeTone.brand
                                : OwnerBadgeTone.success,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: spacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: spacing.xs),
                    child: Text(
                      formatRupiah(menu.basePrice),
                      textAlign: TextAlign.end,
                      style: textTheme.titleMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  MenuAnchor(
                    consumeOutsideTap: true,
                    crossAxisUnconstrained: false,
                    // MenuAnchor menaruh sudut kiri-atas panel di titik asal
                    // bottomEnd tombol dan tidak punya followerAnchor, jadi
                    // offset x negatif selebar panel menyejajarkan tepi kanan
                    // panel dengan tepi kanan tombol, rapat 2 dp di bawahnya.
                    alignmentOffset: const Offset(-_ownerMenuActionWidth, 2),
                    style: ownerMenuStyle(
                      width: _ownerMenuActionWidth,
                      alignment: AlignmentDirectional.bottomEnd,
                    ),
                    menuChildren: [
                      MenuItemButton(
                        onPressed: busy ? null : onEdit,
                        style: ownerMenuItemStyle(context),
                        leadingIcon: const Icon(Icons.edit_outlined, size: 20),
                        child: const Text('Ubah menu'),
                      ),
                      MenuItemButton(
                        onPressed: busy ? null : onToggleAvailable,
                        style: ownerMenuItemStyle(
                          context,
                          foreground: menu.isAvailable
                              ? OwnerPalette.chiliDark
                              : OwnerPalette.success,
                        ),
                        leadingIcon: Icon(
                          menu.isAvailable
                              ? Icons.remove_circle_outline_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 20,
                        ),
                        child: Text(
                          menu.isAvailable ? 'Tandai habis' : 'Tandai tersedia',
                        ),
                      ),
                      MenuItemButton(
                        onPressed: busy ? null : onToggleFeatured,
                        style: ownerMenuItemStyle(
                          context,
                          foreground: menu.isFeatured
                              ? OwnerPalette.inkMuted
                              : OwnerPalette.chiliDark,
                        ),
                        leadingIcon: Icon(
                          menu.isFeatured
                              ? Icons.star_border_rounded
                              : Icons.star_rounded,
                          size: 20,
                        ),
                        child: Text(
                          menu.isFeatured
                              ? 'Batalkan unggulan'
                              : 'Jadikan unggulan',
                        ),
                      ),
                    ],
                    builder: (context, controller, child) => IconButton(
                      tooltip: 'Aksi ${menu.name}',
                      style: IconButton.styleFrom(
                        disabledForegroundColor: OwnerPalette.disabledInk,
                      ),
                      onPressed: busy
                          ? null
                          : () => controller.isOpen
                                ? controller.close()
                                : controller.open(),
                      icon: const Icon(Icons.more_vert_rounded),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: spacing.sm),
          const Divider(height: 1, color: OwnerPalette.border),
          SizedBox(height: 6),
          Row(
            children: [
              AppButton(
                label: 'Ubah',
                icon: Icons.edit_rounded,
                variant: AppButtonVariant.secondary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                onPressed: busy ? null : onEdit,
              ),
              const Spacer(),
              Transform.translate(
                offset: const Offset(4, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OwnerSortButton(
                      tooltip: 'Naikkan urutan ${menu.name}',
                      onPressed: canMoveUp ? onMoveUp : null,
                      icon: Icons.arrow_upward_rounded,
                    ),
                    OwnerSortButton(
                      tooltip: 'Turunkan urutan ${menu.name}',
                      onPressed: canMoveDown ? onMoveDown : null,
                      icon: Icons.arrow_downward_rounded,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class OwnerMenuFormPage extends ConsumerStatefulWidget {
  const OwnerMenuFormPage({super.key, this.menuId});

  final String? menuId;

  @override
  ConsumerState<OwnerMenuFormPage> createState() => _OwnerMenuFormPageState();
}

class _OwnerMenuFormPageState extends ConsumerState<OwnerMenuFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _basePrice = TextEditingController();
  final _compareAtPrice = TextEditingController();
  final _badge = TextEditingController();
  final _cookTime = TextEditingController();
  final _stockQuantity = TextEditingController(text: '0');
  final _stockLowThreshold = TextEditingController(text: '5');

  String? _menuId;
  String? _categoryId;
  bool _available = true;
  bool _featured = false;
  bool _trackStock = false;
  int? _expectedStockQuantity;
  bool _initialized = false;
  bool _saving = false;
  bool _submitAttempted = false;
  bool _pickingImage = false;
  String? _existingImageUrl;
  OwnerMenuImageDraft? _imageDraft;
  bool _removeImage = false;
  final _selectedGroupIds = <String>{};
  final _selectedOptionIds = <String>{};

  @override
  void initState() {
    super.initState();
    _menuId = widget.menuId;
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _description,
      _basePrice,
      _compareAtPrice,
      _badge,
      _cookTime,
      _stockQuantity,
      _stockLowThreshold,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initialize(OwnerSnapshot snapshot) {
    if (_initialized) return;
    _initialized = true;
    final menu = _menuId == null ? null : snapshot.menuById(_menuId!);
    if (menu != null) {
      _name.text = menu.name;
      _description.text = menu.description;
      _categoryId = menu.categoryId;
      _basePrice.text = '${menu.basePrice}';
      _compareAtPrice.text = menu.compareAtPrice?.toString() ?? '';
      _existingImageUrl = menu.imageUrl;
      _badge.text = menu.badge ?? '';
      _cookTime.text = menu.cookTimeMinutes?.toString() ?? '';
      _available = menu.isAvailable;
      _featured = menu.isFeatured;
      _trackStock = menu.trackStock;
      _stockQuantity.text = '${menu.stockQuantity}';
      _stockLowThreshold.text = '${menu.stockLowThreshold}';
      _expectedStockQuantity = menu.stockQuantity;
      _selectedGroupIds.addAll(
        snapshot.menuGroupLinks
            .where((link) => link.menuId == menu.id)
            .map((link) => link.groupId),
      );
      _selectedOptionIds.addAll(
        snapshot.menuOptionLinks
            .where((link) => link.menuId == menu.id)
            .map((link) => link.optionId),
      );
      // Bila data lama tidak konsisten, grup dari opsi terpilih tetap terlihat.
      for (final option in snapshot.options) {
        if (_selectedOptionIds.contains(option.id)) {
          _selectedGroupIds.add(option.groupId);
        }
      }
    } else if (snapshot.categories.isNotEmpty) {
      _categoryId = snapshot.categories.first.id;
    }
  }

  Future<void> _pickImage() async {
    if (_saving || _pickingImage) return;
    OwnerMenuImageSource? source;
    if (kIsWeb) {
      // Web memilih file lewat galeri; kamera web tidak dijanjikan.
      source = OwnerMenuImageSource.gallery;
    } else {
      source = await showModalBottomSheet<OwnerMenuImageSource>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('Pilih dari galeri'),
                onTap: () =>
                    Navigator.of(sheetContext)
                        .pop(OwnerMenuImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded),
                title: const Text('Ambil foto'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(OwnerMenuImageSource.camera),
              ),
            ],
          ),
        ),
      );
    }
    if (source == null || !mounted) return;

    setState(() => _pickingImage = true);
    try {
      final draft = await ref.read(ownerMenuImagePickerProvider)(source);
      if (!mounted || draft == null) return;
      setState(() {
        _imageDraft = draft;
        _removeImage = false;
      });
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  void _deleteImage() {
    if (_saving || _pickingImage) return;
    setState(() {
      _imageDraft = null;
      _removeImage = _existingImageUrl != null;
    });
  }

  Future<void> _save(OwnerSnapshot snapshot) async {
    if (_saving) return;
    setState(() => _submitAttempted = true);
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      showOwnerMessage(context, 'Pilih kategori menu terlebih dahulu.');
      return;
    }

    setState(() => _saving = true);
    try {
      final id = await ref
          .read(ownerRepositoryProvider)
          .saveMenu(
            OwnerMenuInput(
              id: _menuId,
              name: _name.text.trim(),
              description: _description.text.trim(),
              categoryId: _categoryId!,
              basePrice: parseOwnerInt(_basePrice.text)!,
              compareAtPrice: parseOwnerInt(_compareAtPrice.text),
              imageUrl: _existingImageUrl,
              imageDraft: _imageDraft,
              removeImage: _removeImage,
              badge: _badge.text.trim(),
              cookTimeMinutes: parseOwnerInt(_cookTime.text),
              isAvailable: _available,
              isFeatured: _featured,
              trackStock: snapshot.stockSchemaAvailable ? _trackStock : null,
              stockQuantity: snapshot.stockSchemaAvailable
                  ? parseOwnerInt(_stockQuantity.text) ?? 0
                  : null,
              stockLowThreshold: snapshot.stockSchemaAvailable
                  ? parseOwnerInt(_stockLowThreshold.text) ?? 5
                  : null,
              expectedStockQuantity: _expectedStockQuantity,
            ),
            groupIds: {..._selectedGroupIds},
            optionIds: {..._selectedOptionIds},
          );
      _menuId = id;
      invalidateOwnerData(ref);
      if (!mounted) return;
      showOwnerMessage(context, 'Menu berhasil disimpan.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.ownerMenu);
      }
    } on OwnerPartialSaveFailure catch (error) {
      _menuId = error.menuId;
      _existingImageUrl = error.imageUrl;
      _imageDraft = null;
      _removeImage = false;
      invalidateOwnerData(ref);
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(ownerSnapshotProvider);
    final snapshot = snapshotAsync.value;
    if (snapshot != null) _initialize(snapshot);
    final editingMissing =
        snapshot != null &&
        widget.menuId != null &&
        snapshot.menuById(widget.menuId!) == null &&
        _menuId == widget.menuId;

    return OwnerFormScaffold(
      title: widget.menuId == null ? 'Tambah Menu' : 'Ubah Menu',
      saving: _saving,
      onSave: snapshot == null || editingMissing ? null : () => _save(snapshot),
      child: OwnerAsyncBody<OwnerSnapshot>(
        value: snapshotAsync,
        loadingLabel: 'Memuat form menu…',
        errorTitle: 'Form menu gagal dimuat',
        onRetry: () => ref.invalidate(ownerSnapshotProvider),
        builder: (data) {
          if (editingMissing) {
            return const OwnerEmptyCard(
              icon: Icons.restaurant_menu_rounded,
              title: 'Menu tidak ditemukan',
              message: 'Menu ini mungkin sudah dihapus. Kembali ke daftar.',
            );
          }
          return Form(
            key: _formKey,
            autovalidateMode: _submitAttempted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: OwnerScrollBody(
              children: [
                OwnerFormSection(
                  title: 'Informasi menu',
                  children: [
                    OwnerTextField(
                      controller: _name,
                      label: 'Nama menu',
                      hintText: 'Contoh: Seblak Original',
                      textCapitalization: TextCapitalization.words,
                      validator: (value) =>
                          ownerCatalogNameValidator(value, 'Nama menu'),
                    ),
                    ownerFieldGap(context),
                    if (data.categories.isEmpty)
                      OwnerEmptyCard(
                        icon: Icons.category_outlined,
                        title: 'Belum ada kategori',
                        message: 'Buat kategori dulu sebelum menambah menu.',
                        actionLabel: 'Buat Kategori',
                        onAction: () =>
                            context.push(AppRoutes.ownerCategoryNew),
                      )
                    else
                      OwnerDropdownField<String>(
                        label: 'Kategori',
                        value: _categoryId,
                        items: data.categories.map((c) => c.id).toList(),
                        labelFor: (id) =>
                            data.categoryById(id)?.name ?? 'Kategori',
                        validator: (value) =>
                            value == null ? 'Kategori wajib dipilih.' : null,
                        onChanged: (value) =>
                            setState(() => _categoryId = value),
                      ),
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _description,
                      label: 'Deskripsi',
                      hintText: 'Jelaskan menu secara singkat',
                      minLines: 3,
                      maxLines: 5,
                    ),
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                OwnerFormSection(
                  title: 'Harga & tampilan',
                  children: [
                    OwnerTwoColumnFields(
                      first: OwnerTextField(
                        controller: _basePrice,
                        label: 'Harga dasar (Rp)',
                        hintText: '12000',
                        keyboardType: TextInputType.number,
                        validator: (value) => ownerIntValidator(
                          value,
                          label: 'Harga dasar',
                          min: 0,
                        ),
                      ),
                      second: OwnerTextField(
                        controller: _compareAtPrice,
                        label: 'Harga coret (Rp, opsional)',
                        hintText: '15000',
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          final error = ownerIntValidator(
                            value,
                            label: 'Harga coret',
                            required: false,
                            min: 0,
                          );
                          if (error != null) return error;
                          final compare = parseOwnerInt(value ?? '');
                          final base = parseOwnerInt(_basePrice.text);
                          if (compare != null &&
                              base != null &&
                              compare <= base) {
                            return 'Harga coret harus lebih besar dari harga dasar.';
                          }
                          return null;
                        },
                      ),
                    ),
                    ownerFieldGap(context),
                    _OwnerMenuImageField(
                      existingImageUrl: _existingImageUrl,
                      draft: _imageDraft,
                      removed: _removeImage,
                      busy: _saving || _pickingImage,
                      onPick: _pickImage,
                      onDelete: _deleteImage,
                    ),
                    ownerFieldGap(context),
                    OwnerTwoColumnFields(
                      first: OwnerTextField(
                        controller: _badge,
                        label: 'Badge (opsional)',
                        hintText: 'Best Seller',
                      ),
                      second: OwnerTextField(
                        controller: _cookTime,
                        label: 'Estimasi masak (menit, opsional)',
                        keyboardType: TextInputType.number,
                        validator: (value) => ownerIntValidator(
                          value,
                          label: 'Estimasi masak',
                          required: false,
                          min: 0,
                        ),
                      ),
                    ),
                    SizedBox(height: context.spacing.sm),
                    OwnerSwitchTile(
                      title: 'Tersedia',
                      subtitle: 'Matikan untuk menandai menu habis.',
                      value: _available,
                      onChanged: (value) => setState(() => _available = value),
                    ),
                    OwnerSwitchTile(
                      title: 'Menu unggulan',
                      subtitle: 'Ditampilkan sebagai menu pilihan di Beranda.',
                      value: _featured,
                      onChanged: (value) => setState(() => _featured = value),
                    ),
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                OwnerFormSection(
                  title: 'Stok porsi tetap',
                  subtitle:
                      'Hanya untuk menu paket tetap. Seblak Prasmanan '
                      'biarkan mati, stoknya diatur lewat topping.',
                  children: [
                    if (!data.stockSchemaAvailable)
                      const Text(
                        'Stok belum aktif di database. Menu tetap bisa '
                        'disimpan; terapkan migrasi stok dulu untuk '
                        'mengaktifkan lacak stok.',
                      )
                    else ...[
                      OwnerSwitchTile(
                        title: 'Lacak stok porsi',
                        subtitle:
                            'Menu habis otomatis saat stok nol dan '
                            'berkurang saat pesanan dibuat.',
                        value: _trackStock,
                        onChanged: (value) =>
                            setState(() => _trackStock = value),
                      ),
                      SizedBox(height: context.spacing.md),
                      OwnerTwoColumnFields(
                        first: OwnerTextField(
                          controller: _stockQuantity,
                          label: 'Jumlah stok',
                          keyboardType: TextInputType.number,
                          validator: (value) => ownerIntValidator(
                            value,
                            label: 'Jumlah stok',
                            min: 0,
                          ),
                        ),
                        second: OwnerTextField(
                          controller: _stockLowThreshold,
                          label: 'Peringatan menipis',
                          keyboardType: TextInputType.number,
                          validator: (value) => ownerIntValidator(
                            value,
                            label: 'Peringatan menipis',
                            min: 0,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                OwnerFormSection(
                  title: 'Grup & opsi yang ditawarkan',
                  subtitle: 'Pilih grup dulu, lalu opsi di dalamnya. Opsi nonaktif tetap terlihat.',
                  children: [
                    if (data.groups.isEmpty)
                      const Text(
                        'Belum ada grup opsi. Menu tetap bisa disimpan tanpa opsi.',
                      )
                    else
                      for (final group in data.groups) ...[
                        _MenuGroupSelection(
                          group: group,
                          options: data.options
                              .where((option) => option.groupId == group.id)
                              .toList(),
                          groupSelected: _selectedGroupIds.contains(group.id),
                          selectedOptionIds: _selectedOptionIds,
                          onGroupChanged: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedGroupIds.add(group.id);
                              } else {
                                _selectedGroupIds.remove(group.id);
                                _selectedOptionIds.removeWhere(
                                  (id) => data.options.any(
                                    (option) =>
                                        option.id == id &&
                                        option.groupId == group.id,
                                  ),
                                );
                              }
                            });
                          },
                          onOptionChanged: (option, selected) {
                            setState(() {
                              if (selected) {
                                _selectedGroupIds.add(group.id);
                                _selectedOptionIds.add(option.id);
                              } else {
                                _selectedOptionIds.remove(option.id);
                              }
                            });
                          },
                        ),
                        SizedBox(height: context.spacing.md),
                      ],
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OwnerMenuImageField extends StatelessWidget {
  const _OwnerMenuImageField({
    required this.existingImageUrl,
    required this.draft,
    required this.removed,
    required this.busy,
    required this.onPick,
    required this.onDelete,
  });

  final String? existingImageUrl;
  final OwnerMenuImageDraft? draft;
  final bool removed;
  final bool busy;
  final VoidCallback onPick;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final hasExisting =
        !removed &&
        existingImageUrl != null &&
        existingImageUrl!.trim().isNotEmpty;
    final hasImage = draft != null || hasExisting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Foto menu',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: OwnerPalette.ink, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: context.spacing.sm),
        ClipRRect(
          borderRadius: context.radius.lgRadius,
          child: SizedBox(
            height: 180,
            width: double.infinity,
            child: draft != null
                ? Image.memory(
                    draft!.bytes,
                    fit: BoxFit.cover,
                    semanticLabel: 'Pratinjau foto menu baru',
                  )
                : hasExisting
                ? AppNetworkImage(
                    url: existingImageUrl!.trim(),
                    height: 180,
                    width: double.infinity,
                    semanticLabel: 'Foto menu saat ini',
                  )
                : ColoredBox(
                    color: OwnerPalette.surfaceMuted,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.image_outlined,
                          size: 36,
                          color: OwnerPalette.inkMuted,
                        ),
                        SizedBox(height: context.spacing.sm),
                        const Text(
                          'Belum ada foto menu',
                          style: TextStyle(
                            color: OwnerPalette.inkMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'Pelanggan melihat foto stok sementara.',
                          style: TextStyle(color: OwnerPalette.inkMuted),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        SizedBox(height: context.spacing.sm),
        Wrap(
          spacing: context.spacing.sm,
          runSpacing: context.spacing.sm,
          children: [
            AppButton(
              label: hasImage ? 'Ganti foto' : 'Pilih foto',
              icon: Icons.add_a_photo_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: busy ? null : onPick,
            ),
            if (hasImage)
              AppButton(
                label: 'Hapus foto',
                icon: Icons.delete_outline_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: busy ? null : onDelete,
              ),
          ],
        ),
        SizedBox(height: context.spacing.xs),
        const Text(
          'JPEG, PNG, atau WebP. Foto diperkecil maksimal 1600 px dan 2 MB.',
          style: TextStyle(color: OwnerPalette.inkMuted),
        ),
      ],
    );
  }
}

class _MenuGroupSelection extends StatelessWidget {
  const _MenuGroupSelection({
    required this.group,
    required this.options,
    required this.groupSelected,
    required this.selectedOptionIds,
    required this.onGroupChanged,
    required this.onOptionChanged,
  });

  final OwnerOptionGroup group;
  final List<OwnerOption> options;
  final bool groupSelected;
  final Set<String> selectedOptionIds;
  final ValueChanged<bool> onGroupChanged;
  final void Function(OwnerOption option, bool selected) onOptionChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.all(context.spacing.md),
      decoration: BoxDecoration(
        color: OwnerPalette.surface,
        borderRadius: context.radius.mdRadius,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: groupSelected,
              onChanged: (value) => onGroupChanged(value ?? false),
              title: Text(
                group.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${group.isSingle ? 'Pilihan tunggal' : 'Pilihan banyak'} · '
                '${group.isRequired ? 'Wajib' : 'Opsional'} · '
                'min ${group.minSelect}'
                '${group.maxSelect == null ? '' : ' · maks ${group.maxSelect}'}',
              ),
            ),
            if (options.isEmpty)
              const Padding(
                padding: EdgeInsets.only(left: 48),
                child: Text('Belum ada opsi di grup ini.'),
              )
            else
              for (final option in options)
                CheckboxListTile(
                  contentPadding: const EdgeInsets.only(left: 32),
                  controlAffinity: ListTileControlAffinity.leading,
                  value: selectedOptionIds.contains(option.id),
                  onChanged: groupSelected
                      ? (value) => onOptionChanged(option, value ?? false)
                      : null,
                  title: Wrap(
                    spacing: context.spacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        option.name,
                        style: TextStyle(
                          color: groupSelected
                              ? OwnerPalette.ink
                              : OwnerPalette.disabledInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!option.isActive)
                        const OwnerBadge(
                          label: 'Nonaktif',
                          tone: OwnerBadgeTone.danger,
                        ),
                    ],
                  ),
                  subtitle: Text(
                    option.priceDelta == 0
                        ? 'Tanpa tambahan harga'
                        : option.priceDelta > 0
                        ? '+${formatRupiah(option.priceDelta)}'
                        : '-${formatRupiah(-option.priceDelta)}',
                    style: TextStyle(
                      color: groupSelected
                          ? OwnerPalette.inkMuted
                          : OwnerPalette.disabledInk,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
