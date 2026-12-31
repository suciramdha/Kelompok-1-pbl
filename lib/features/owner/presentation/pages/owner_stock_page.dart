import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../domain/entities/owner_models.dart';
import '../providers/owner_providers.dart';
import '../widgets/owner_widgets.dart';

/// Halaman stok hybrid owner.
///
/// Topping adalah stok bersama lintas grup opsi. Menu hanya tampil di
/// kelompok porsi tetap bila owner mengaktifkan lacak stok pada menu itu;
/// Seblak Prasmanan sengaja tidak dipaksa punya stok porsi.
class OwnerStockPage extends ConsumerStatefulWidget {
  const OwnerStockPage({super.key});

  @override
  ConsumerState<OwnerStockPage> createState() => _OwnerStockPageState();
}

class _OwnerStockPageState extends ConsumerState<OwnerStockPage> {
  final _searchController = TextEditingController();
  String _query = '';
  final _busyIds = <String>{};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _adjustTopping(OwnerStockItem item, int delta) async {
    if (_busyIds.contains(item.id)) return;
    setState(() => _busyIds.add(item.id));
    try {
      await ref
          .read(ownerRepositoryProvider)
          .adjustToppingStock(item.id, delta);
      invalidateOwnerData(ref);
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _busyIds.remove(item.id));
    }
  }

  Future<void> _adjustMenu(OwnerMenu menu, int delta) async {
    if (_busyIds.contains(menu.id)) return;
    setState(() => _busyIds.add(menu.id));
    try {
      await ref.read(ownerRepositoryProvider).adjustMenuStock(menu.id, delta);
      invalidateOwnerData(ref);
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _busyIds.remove(menu.id));
    }
  }

  Future<void> _editTopping(OwnerStockItem item) async {
    final result = await showModalBottomSheet<_StockEditResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _StockEditSheet(
        title: 'Ubah Stok Topping',
        initialName: item.name,
        initialTrackStock: item.trackStock,
        initialQuantity: item.quantity,
        initialLowThreshold: item.lowThreshold,
        nameEditable: true,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _busyIds.add(item.id));
    try {
      await ref
          .read(ownerRepositoryProvider)
          .saveToppingStock(
            OwnerStockInput(
              id: item.id,
              name: result.name,
              trackStock: result.trackStock,
              quantity: result.quantity,
              lowThreshold: result.lowThreshold,
              expectedQuantity: item.quantity,
            ),
          );
      invalidateOwnerData(ref);
      if (mounted) showOwnerMessage(context, 'Stok ${result.name} disimpan.');
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _busyIds.remove(item.id));
    }
  }

  Future<void> _editMenu(OwnerMenu menu) async {
    final result = await showModalBottomSheet<_StockEditResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _StockEditSheet(
        title: 'Ubah Stok Menu',
        initialName: menu.name,
        initialTrackStock: menu.trackStock,
        initialQuantity: menu.stockQuantity,
        initialLowThreshold: menu.stockLowThreshold,
        nameEditable: false,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _busyIds.add(menu.id));
    try {
      await ref
          .read(ownerRepositoryProvider)
          .saveMenuStock(
            menuId: menu.id,
            trackStock: result.trackStock,
            quantity: result.quantity,
            lowThreshold: result.lowThreshold,
            expectedQuantity: menu.stockQuantity,
          );
      invalidateOwnerData(ref);
      if (mounted) showOwnerMessage(context, 'Stok ${menu.name} disimpan.');
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _busyIds.remove(menu.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(ownerSnapshotProvider);
    return OwnerShell(
      section: OwnerSection.stock,
      child: OwnerAsyncBody<OwnerSnapshot>(
        value: snapshotAsync,
        loadingLabel: 'Memuat stok…',
        errorTitle: 'Stok gagal dimuat',
        onRetry: () => ref.invalidate(ownerSnapshotProvider),
        builder: (snapshot) {
          if (!snapshot.stockSchemaAvailable) {
            return OwnerScrollBody(
              children: const [
                OwnerEmptyCard(
                  icon: Icons.inventory_2_outlined,
                  title: 'Stok belum aktif di database',
                  message:
                      'Migrasi stok hybrid belum diterapkan ke Supabase. '
                      'Katalog lama tetap jalan; terapkan migrasi lewat '
                      'Dashboard dulu, lalu muat ulang halaman ini.',
                ),
              ],
            );
          }

          final query = _query.trim().toLowerCase();
          final toppings = snapshot.stockItems.where((item) {
            if (query.isEmpty) return true;
            final linked = _linkedLabel(snapshot, item.id).toLowerCase();
            return item.name.toLowerCase().contains(query) ||
                linked.contains(query);
          }).toList();
          final menus = snapshot.menus
              .where((menu) => menu.trackStock)
              .where(
                (menu) =>
                    query.isEmpty || menu.name.toLowerCase().contains(query),
              )
              .toList();
          final trackedToppings = snapshot.stockItems
              .where((item) => item.trackStock)
              .length;
          final lowCount =
              snapshot.stockItems.where((item) => item.isLow).length +
              snapshot.menus.where((menu) => menu.isStockLow).length;
          final outCount =
              snapshot.stockItems.where((item) => item.isOut).length +
              snapshot.menus.where((menu) => menu.isStockOut).length;

          return OwnerScrollBody(
            onRefresh: () async {
              ref.invalidate(ownerSnapshotProvider);
              await ref.read(ownerSnapshotProvider.future);
            },
            children: [
              OwnerStatGrid(
                stats: [
                  OwnerStat(
                    label: 'Topping dilacak',
                    value: '$trackedToppings',
                    icon: Icons.inventory_2_rounded,
                  ),
                  OwnerStat(
                    label: 'Menu porsi dilacak',
                    value:
                        '${snapshot.menus.where((m) => m.trackStock).length}',
                    icon: Icons.restaurant_menu_rounded,
                  ),
                  OwnerStat(
                    label: 'Stok menipis',
                    value: '$lowCount',
                    icon: Icons.warning_amber_rounded,
                  ),
                  OwnerStat(
                    label: 'Stok habis',
                    value: '$outCount',
                    icon: Icons.remove_shopping_cart_rounded,
                  ),
                ],
              ),
              SizedBox(height: context.spacing.lg),
              OwnerSearchField(
                controller: _searchController,
                hint: 'Cari topping atau menu porsi',
                onChanged: (value) => setState(() => _query = value),
              ),
              SizedBox(height: context.spacing.lg),
              const OwnerSectionTitle(
                title: 'Stok Topping',
                subtitle:
                    'Satu angka bersama untuk topping yang sama di '
                    'Prasmanan dan Topping Tambahan.',
              ),
              SizedBox(height: context.spacing.md),
              if (toppings.isEmpty)
                const OwnerEmptyCard(
                  icon: Icons.inventory_2_outlined,
                  title: 'Tidak ada topping yang cocok',
                  message:
                      'Topping muncul sesudah migrasi menautkan opsi '
                      'topping, atau buat tautan dari form opsi.',
                )
              else
                for (final item in toppings) ...[
                  _StockCard(
                    name: item.name,
                    subtitle: _linkedLabel(snapshot, item.id),
                    trackStock: item.trackStock,
                    quantity: item.quantity,
                    lowThreshold: item.lowThreshold,
                    busy: _busyIds.contains(item.id),
                    onMinus: () => _adjustTopping(item, -1),
                    onPlus: () => _adjustTopping(item, 1),
                    onEdit: () => _editTopping(item),
                  ),
                  SizedBox(height: context.spacing.md),
                ],
              SizedBox(height: context.spacing.sm),
              const OwnerSectionTitle(
                title: 'Menu Porsi Tetap',
                subtitle:
                    'Hanya menu yang lacak stok porsinya diaktifkan. '
                    'Seblak Prasmanan tidak perlu masuk kelompok ini.',
              ),
              SizedBox(height: context.spacing.md),
              if (menus.isEmpty)
                const OwnerEmptyCard(
                  icon: Icons.restaurant_menu_rounded,
                  title: 'Belum ada menu porsi yang dilacak',
                  message:
                      'Aktifkan Lacak stok porsi dari form menu paket '
                      'tetap, misalnya ayam penyet.',
                )
              else
                for (final menu in menus) ...[
                  _StockCard(
                    name: menu.name,
                    subtitle:
                        snapshot.categoryById(menu.categoryId)?.name ??
                        'Menu porsi tetap',
                    trackStock: menu.trackStock,
                    quantity: menu.stockQuantity,
                    lowThreshold: menu.stockLowThreshold,
                    busy: _busyIds.contains(menu.id),
                    onMinus: () => _adjustMenu(menu, -1),
                    onPlus: () => _adjustMenu(menu, 1),
                    onEdit: () => _editMenu(menu),
                  ),
                  SizedBox(height: context.spacing.md),
                ],
            ],
          );
        },
      ),
    );
  }

  String _linkedLabel(OwnerSnapshot snapshot, String stockItemId) {
    final labels = <String>[];
    for (final option in snapshot.options) {
      if (option.stockItemId != stockItemId) continue;
      final group = snapshot.groupById(option.groupId)?.name;
      labels.add(group == null ? option.name : '${option.name} · $group');
    }
    if (labels.isEmpty) return 'Belum tertaut ke opsi topping';
    return 'Dipakai: ${labels.join(', ')}';
  }
}

class _StockCard extends StatelessWidget {
  const _StockCard({
    required this.name,
    required this.subtitle,
    required this.trackStock,
    required this.quantity,
    required this.lowThreshold,
    required this.busy,
    required this.onMinus,
    required this.onPlus,
    required this.onEdit,
  });

  final String name;
  final String subtitle;
  final bool trackStock;
  final int quantity;
  final int lowThreshold;
  final bool busy;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isOut = trackStock && quantity <= 0;
    final isLow = trackStock && quantity > 0 && quantity <= lowThreshold;
    final badge = !trackStock
        ? const OwnerBadge(label: 'Tanpa lacak stok')
        : isOut
        ? const OwnerBadge(label: 'Habis', tone: OwnerBadgeTone.danger)
        : isLow
        ? OwnerBadge(
            label: 'Sisa $quantity · Menipis',
            tone: OwnerBadgeTone.brand,
          )
        : OwnerBadge(label: 'Sisa $quantity', tone: OwnerBadgeTone.success);

    return OwnerCard(
      padding: EdgeInsets.all(context.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: context.spacing.xs),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: OwnerPalette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: context.spacing.sm),
              badge,
            ],
          ),
          SizedBox(height: context.spacing.md),
          Row(
            children: [
              IconButton.filledTonal(
                tooltip: 'Kurangi stok $name',
                onPressed: !trackStock || busy || quantity <= 0
                    ? null
                    : onMinus,
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      trackStock ? '$quantity' : '—',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      trackStock ? 'stok tersedia' : 'tidak dilacak',
                      style: textTheme.labelSmall?.copyWith(
                        color: OwnerPalette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Tambah stok $name',
                onPressed: !trackStock || busy ? null : onPlus,
                icon: const Icon(Icons.add_rounded),
              ),
              SizedBox(width: context.spacing.sm),
              AppButton(
                label: 'Ubah',
                icon: Icons.edit_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: busy ? null : onEdit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StockEditResult {
  const _StockEditResult({
    required this.name,
    required this.trackStock,
    required this.quantity,
    required this.lowThreshold,
  });

  final String name;
  final bool trackStock;
  final int quantity;
  final int lowThreshold;
}

class _StockEditSheet extends StatefulWidget {
  const _StockEditSheet({
    required this.title,
    required this.initialName,
    required this.initialTrackStock,
    required this.initialQuantity,
    required this.initialLowThreshold,
    required this.nameEditable,
  });

  final String title;
  final String initialName;
  final bool initialTrackStock;
  final int initialQuantity;
  final int initialLowThreshold;
  final bool nameEditable;

  @override
  State<_StockEditSheet> createState() => _StockEditSheetState();
}

class _StockEditSheetState extends State<_StockEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _quantity;
  late final TextEditingController _lowThreshold;
  late bool _trackStock;
  bool _submitAttempted = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
    _quantity = TextEditingController(text: '${widget.initialQuantity}');
    _lowThreshold = TextEditingController(
      text: '${widget.initialLowThreshold}',
    );
    _trackStock = widget.initialTrackStock;
  }

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _lowThreshold.dispose();
    super.dispose();
  }

  void _save() {
    setState(() => _submitAttempted = true);
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _StockEditResult(
        name: _name.text.trim(),
        trackStock: _trackStock,
        quantity: parseOwnerInt(_quantity.text) ?? 0,
        lowThreshold: parseOwnerInt(_lowThreshold.text) ?? 5,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return OwnerThemeScope(
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.spacing.margin,
            context.spacing.sm,
            context.spacing.margin,
            context.spacing.lg + bottom,
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: _submitAttempted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: context.spacing.md),
                  OwnerTextField(
                    controller: _name,
                    label: 'Nama stok',
                    enabled: widget.nameEditable,
                    validator: (value) =>
                        ownerCatalogNameValidator(value, 'Nama stok'),
                  ),
                  SizedBox(height: context.spacing.md),
                  OwnerSwitchTile(
                    title: 'Lacak stok',
                    subtitle:
                        'Matikan bila stok tidak perlu dibatasi. '
                        'Pelanggan tetap bisa memesan selama aktif.',
                    value: _trackStock,
                    onChanged: (value) => setState(() => _trackStock = value),
                  ),
                  SizedBox(height: context.spacing.md),
                  OwnerTwoColumnFields(
                    first: OwnerTextField(
                      controller: _quantity,
                      label: 'Jumlah stok',
                      keyboardType: TextInputType.number,
                      validator: (value) => ownerIntValidator(
                        value,
                        label: 'Jumlah stok',
                        min: 0,
                      ),
                    ),
                    second: OwnerTextField(
                      controller: _lowThreshold,
                      label: 'Peringatan menipis',
                      keyboardType: TextInputType.number,
                      validator: (value) => ownerIntValidator(
                        value,
                        label: 'Peringatan menipis',
                        min: 0,
                      ),
                    ),
                  ),
                  SizedBox(height: context.spacing.lg),
                  AppButton(
                    label: 'Simpan Stok',
                    icon: Icons.save_rounded,
                    expand: true,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
