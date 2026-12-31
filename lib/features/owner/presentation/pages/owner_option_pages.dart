import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/utils/rupiah.dart';
import '../../domain/entities/owner_models.dart';
import '../providers/owner_providers.dart';
import '../widgets/owner_widgets.dart';

enum _OptionActiveFilter { all, active, inactive }

class OwnerOptionsPage extends ConsumerStatefulWidget {
  const OwnerOptionsPage({super.key});

  @override
  ConsumerState<OwnerOptionsPage> createState() => _OwnerOptionsPageState();
}

class _OwnerOptionsPageState extends ConsumerState<OwnerOptionsPage> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _groupId;
  String? _type;
  _OptionActiveFilter _activeFilter = _OptionActiveFilter.all;
  final _busyIds = <String>{};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _run(String id, Future<void> Function() action) async {
    if (_busyIds.contains(id)) return;
    setState(() => _busyIds.add(id));
    try {
      await action();
      invalidateOwnerData(ref);
    } catch (error) {
      if (mounted) showOwnerMessage(context, ownerFailureMessage(error));
    } finally {
      if (mounted) setState(() => _busyIds.remove(id));
    }
  }

  Future<void> _moveGroup(
    OwnerSnapshot snapshot,
    OwnerOptionGroup group,
    int delta,
  ) async {
    final ordered = [...snapshot.groups]
      ..sort((a, b) {
        final bySort = a.sortOrder.compareTo(b.sortOrder);
        return bySort != 0 ? bySort : a.name.compareTo(b.name);
      });
    final index = ordered.indexWhere((item) => item.id == group.id);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= ordered.length) return;
    final moved = ordered.removeAt(index);
    ordered.insert(target, moved);
    await _run(
      group.id,
      () => ref.read(ownerRepositoryProvider).reorderOptionGroups([
        for (final item in ordered) item.id,
      ]),
    );
  }

  Future<void> _moveOption(
    OwnerSnapshot snapshot,
    OwnerOption option,
    int delta,
  ) async {
    final ordered =
        snapshot.options
            .where((item) => item.groupId == option.groupId)
            .toList()
          ..sort((a, b) {
            final bySort = a.sortOrder.compareTo(b.sortOrder);
            return bySort != 0 ? bySort : a.name.compareTo(b.name);
          });
    final index = ordered.indexWhere((item) => item.id == option.id);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= ordered.length) return;
    final moved = ordered.removeAt(index);
    ordered.insert(target, moved);
    await _run(
      option.id,
      () => ref.read(ownerRepositoryProvider).reorderOptions([
        for (final item in ordered) item.id,
      ]),
    );
  }

  bool _optionCanMove(OwnerSnapshot snapshot, OwnerOption option, int delta) {
    final siblings =
        snapshot.options
            .where((item) => item.groupId == option.groupId)
            .toList()
          ..sort((a, b) {
            final bySort = a.sortOrder.compareTo(b.sortOrder);
            return bySort != 0 ? bySort : a.name.compareTo(b.name);
          });
    final index = siblings.indexWhere((item) => item.id == option.id);
    final target = index + delta;
    return index >= 0 && target >= 0 && target < siblings.length;
  }

  Future<void> _deleteGroup(
    OwnerSnapshot snapshot,
    OwnerOptionGroup group,
  ) async {
    final optionCount = snapshot.optionCountForGroup(group.id);
    final menuCount = snapshot.menuGroupLinks
        .where((link) => link.groupId == group.id)
        .length;
    final confirmed = await showOwnerConfirmDialog(
      context,
      title: 'Hapus grup opsi?',
      message:
          'Grup ${group.name} akan dihapus permanen beserta $optionCount '
          'opsi di dalamnya dan tautannya ke $menuCount menu. Opsi di '
          'keranjang pelanggan juga ikut terhapus. Tindakan ini tidak bisa '
          'dibatalkan.',
      confirmLabel: 'Hapus permanen',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _run(
      group.id,
      () => ref.read(ownerRepositoryProvider).deleteOptionGroup(group.id),
    );
    if (mounted) showOwnerMessage(context, 'Grup opsi berhasil dihapus.');
  }

  Future<void> _deleteOption(OwnerSnapshot snapshot, OwnerOption option) async {
    final menuCount = snapshot.menuOptionLinks
        .where((link) => link.optionId == option.id)
        .length;
    final confirmed = await showOwnerConfirmDialog(
      context,
      title: 'Hapus opsi?',
      message:
          'Opsi ${option.name} akan dihapus permanen dan lepas dari '
          '$menuCount menu. Opsi yang sama di keranjang pelanggan juga ikut '
          'terhapus. Untuk berhenti menjual sementara, lebih aman '
          'nonaktifkan opsi.',
      confirmLabel: 'Hapus permanen',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _run(
      option.id,
      () => ref.read(ownerRepositoryProvider).deleteOption(option.id),
    );
    if (mounted) showOwnerMessage(context, 'Opsi berhasil dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(ownerSnapshotProvider);
    return OwnerShell(
      section: OwnerSection.options,
      child: OwnerAsyncBody<OwnerSnapshot>(
        value: snapshotAsync,
        loadingLabel: 'Memuat opsi owner…',
        errorTitle: 'Opsi gagal dimuat',
        onRetry: () => ref.invalidate(ownerSnapshotProvider),
        builder: (snapshot) {
          final query = _query.trim().toLowerCase();
          bool matchesText(String name) =>
              query.isEmpty || name.toLowerCase().contains(query);
          final options =
              snapshot.options.where((option) {
                final group = snapshot.groupById(option.groupId);
                final matchesActive = switch (_activeFilter) {
                  _OptionActiveFilter.all => true,
                  _OptionActiveFilter.active => option.isActive,
                  _OptionActiveFilter.inactive => !option.isActive,
                };
                final matchesSearch =
                    matchesText(option.name) ||
                    (group != null && matchesText(group.name));
                return matchesSearch &&
                    (_groupId == null || option.groupId == _groupId) &&
                    (_type == null || group?.type == _type) &&
                    matchesActive;
              }).toList()..sort((a, b) {
                final groupA = snapshot.groupById(a.groupId);
                final groupB = snapshot.groupById(b.groupId);
                final byGroup = (groupA?.sortOrder ?? 0).compareTo(
                  groupB?.sortOrder ?? 0,
                );
                if (byGroup != 0) return byGroup;
                final bySort = a.sortOrder.compareTo(b.sortOrder);
                return bySort != 0 ? bySort : a.name.compareTo(b.name);
              });
          // Grup tidak punya status aktif sendiri. Saat status opsi
          // difilter, daftar grup hanya menjadi konteks bagi opsi yang
          // lolos filter. Tanpa filter status, grup yang namanya cocok
          // pencarian tetap tampil walau belum punya opsi.
          final visibleOptionGroupIds = {
            for (final option in options) option.groupId,
          };
          final groups =
              snapshot.groups.where((group) {
                final matchesGroupFilter =
                    (_groupId == null || group.id == _groupId) &&
                    (_type == null || group.type == _type);
                if (!matchesGroupFilter) return false;
                if (_activeFilter != _OptionActiveFilter.all) {
                  return visibleOptionGroupIds.contains(group.id);
                }
                return matchesText(group.name) ||
                    visibleOptionGroupIds.contains(group.id);
              }).toList()..sort((a, b) {
                final bySort = a.sortOrder.compareTo(b.sortOrder);
                return bySort != 0 ? bySort : a.name.compareTo(b.name);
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
                    label: 'Grup opsi',
                    value: '${snapshot.groups.length}',
                    icon: Icons.folder_rounded,
                  ),
                  OwnerStat(
                    label: 'Total opsi',
                    value: '${snapshot.options.length}',
                    icon: Icons.tune_rounded,
                  ),
                  OwnerStat(
                    label: 'Opsi nonaktif',
                    value:
                        '${snapshot.options.where((o) => !o.isActive).length}',
                    icon: Icons.pause_circle_rounded,
                  ),
                ],
              ),
              SizedBox(height: context.spacing.lg),
              OwnerSearchField(
                controller: _searchController,
                hint: 'Cari nama grup atau opsi',
                onChanged: (value) => setState(() => _query = value),
              ),
              SizedBox(height: context.spacing.md),
              OwnerTwoColumnFields(
                first: OwnerDropdownField<String?>(
                  label: 'Grup',
                  value: _groupId,
                  items: [null, ...snapshot.groups.map((g) => g.id)],
                  labelFor: (id) => id == null
                      ? 'Semua grup'
                      : snapshot.groupById(id)?.name ?? 'Grup',
                  onChanged: (value) => setState(() => _groupId = value),
                ),
                second: OwnerDropdownField<String?>(
                  label: 'Tipe pilihan',
                  value: _type,
                  items: const [null, 'single', 'multi'],
                  labelFor: (value) => switch (value) {
                    'single' => 'Pilihan tunggal',
                    'multi' => 'Pilihan banyak',
                    _ => 'Semua tipe',
                  },
                  onChanged: (value) => setState(() => _type = value),
                ),
              ),
              SizedBox(height: context.spacing.md),
              OwnerChoiceChips<_OptionActiveFilter>(
                values: _OptionActiveFilter.values,
                selected: _activeFilter,
                labelFor: (value) => switch (value) {
                  _OptionActiveFilter.all => 'Semua opsi',
                  _OptionActiveFilter.active => 'Opsi aktif',
                  _OptionActiveFilter.inactive => 'Opsi nonaktif',
                },
                onSelected: (value) => setState(() => _activeFilter = value),
              ),
              if (_activeFilter != _OptionActiveFilter.all) ...[
                SizedBox(height: context.spacing.sm),
                Text(
                  'Grup yang tampil adalah grup yang memiliki opsi '
                  '${_activeFilter == _OptionActiveFilter.active ? 'aktif' : 'nonaktif'}.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              SizedBox(height: context.spacing.xl),
              OwnerSectionTitle(
                title: 'Grup Opsi',
                subtitle: 'Contoh: level pedas, kuah, topping tambahan.',
                action: AppButton(
                  label: 'Tambah Grup',
                  icon: Icons.add_rounded,
                  onPressed: () => context.push(AppRoutes.ownerOptionGroupNew),
                ),
              ),
              SizedBox(height: context.spacing.md),
              if (groups.isEmpty)
                OwnerEmptyCard(
                  icon: Icons.folder_outlined,
                  title: 'Tidak ada grup yang cocok',
                  message: switch (_activeFilter) {
                    _OptionActiveFilter.active =>
                      'Tidak ada grup dengan opsi aktif yang cocok. '
                          'Coba ubah pencarian atau filter.',
                    _OptionActiveFilter.inactive =>
                      'Tidak ada grup dengan opsi nonaktif yang cocok. '
                          'Coba ubah pencarian atau filter.',
                    _OptionActiveFilter.all =>
                      'Coba ubah pencarian atau filter.',
                  },
                )
              else
                for (var index = 0; index < groups.length; index++) ...[
                  _GroupRow(
                    group: groups[index],
                    optionCount: snapshot.optionCountForGroup(groups[index].id),
                    busy: _busyIds.contains(groups[index].id),
                    canMoveUp: index > 0,
                    canMoveDown: index < groups.length - 1,
                    onEdit: () => context.push(
                      AppRoutes.ownerOptionGroupEditPath(groups[index].id),
                    ),
                    onMoveUp: () => _moveGroup(snapshot, groups[index], -1),
                    onMoveDown: () => _moveGroup(snapshot, groups[index], 1),
                    onDelete: () => _deleteGroup(snapshot, groups[index]),
                  ),
                  SizedBox(height: context.spacing.md),
                ],
              SizedBox(height: context.spacing.lg),
              OwnerSectionTitle(
                title: 'Daftar Opsi',
                subtitle: 'Nonaktifkan opsi yang sedang tidak dijual.',
                action: AppButton(
                  label: 'Tambah Opsi',
                  icon: Icons.add_rounded,
                  onPressed: snapshot.groups.isEmpty
                      ? null
                      : () => context.push(AppRoutes.ownerOptionNew),
                ),
              ),
              SizedBox(height: context.spacing.md),
              if (options.isEmpty)
                OwnerEmptyCard(
                  icon: Icons.tune_rounded,
                  title: 'Tidak ada opsi yang cocok',
                  message: snapshot.groups.isEmpty
                      ? 'Buat grup opsi dulu sebelum menambah opsi.'
                      : 'Coba ubah pencarian atau filter.',
                )
              else
                for (final option in options) ...[
                  _OptionRow(
                    option: option,
                    stockItem: snapshot.stockItemById(option.stockItemId),
                    groupName:
                        snapshot.groupById(option.groupId)?.name ?? 'Grup',
                    busy: _busyIds.contains(option.id),
                    canMoveUp: _optionCanMove(snapshot, option, -1),
                    canMoveDown: _optionCanMove(snapshot, option, 1),
                    onEdit: () =>
                        context.push(AppRoutes.ownerOptionEditPath(option.id)),
                    onActiveChanged: (value) => _run(
                      option.id,
                      () => ref
                          .read(ownerRepositoryProvider)
                          .setOptionActive(option.id, value),
                    ),
                    onMoveUp: () => _moveOption(snapshot, option, -1),
                    onMoveDown: () => _moveOption(snapshot, option, 1),
                    onDelete: () => _deleteOption(snapshot, option),
                  ),
                  SizedBox(height: context.spacing.sm),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.group,
    required this.optionCount,
    required this.busy,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onEdit,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDelete,
  });

  final OwnerOptionGroup group;
  final int optionCount;
  final bool busy;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onEdit;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return OwnerCard(
      padding: EdgeInsets.all(context.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: OwnerPalette.chiliDark,
                  borderRadius: context.radius.mdRadius,
                ),
                child: Icon(Icons.folder_rounded, color: Colors.white),
              ),
              SizedBox(width: context.spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            group.name,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ),
                        SizedBox(width: context.spacing.sm),
                        OwnerBadge(label: '$optionCount opsi'),
                      ],
                    ),
                    SizedBox(height: context.spacing.sm),
                    Wrap(
                      spacing: context.spacing.sm,
                      runSpacing: context.spacing.xs,
                      children: [
                        OwnerBadge(
                          label: group.isSingle
                              ? 'Pilihan tunggal'
                              : 'Pilihan banyak',
                        ),
                        OwnerBadge(
                          label: group.isRequired ? 'Wajib' : 'Opsional',
                          tone: group.isRequired
                              ? OwnerBadgeTone.brand
                              : OwnerBadgeTone.neutral,
                        ),
                        OwnerBadge(
                          label:
                              'Min ${group.minSelect}'
                              '${group.maxSelect == null ? '' : ' · Maks ${group.maxSelect}'}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: context.spacing.md),
          OwnerCardActionFooter(
            itemName: group.name,
            deleteTooltip: 'Hapus grup ${group.name}',
            onEdit: busy ? null : onEdit,
            onMoveUp: busy || !canMoveUp ? null : onMoveUp,
            onMoveDown: busy || !canMoveDown ? null : onMoveDown,
            onDelete: busy ? null : onDelete,
          ),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.stockItem,
    required this.groupName,
    required this.busy,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onEdit,
    required this.onActiveChanged,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDelete,
  });

  final OwnerOption option;
  final OwnerStockItem? stockItem;
  final String groupName;
  final bool busy;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onEdit;
  final ValueChanged<bool> onActiveChanged;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return OwnerCard(
      padding: EdgeInsets.symmetric(
        horizontal: context.spacing.md,
        vertical: 10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Switch adalah saudara kolom teks, bukan bagian baris judul:
          // tinggi switch tidak lagi mendorong metadata jauh dari judul.
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: option.isActive
                      ? OwnerPalette.success
                      : OwnerPalette.surfaceStrong,
                  borderRadius: context.radius.mdRadius,
                  border: Border.all(
                    color: option.isActive
                        ? const Color(0xFF065F46)
                        : OwnerPalette.border,
                  ),
                ),
                child: Icon(
                  option.isActive ? Icons.check_rounded : Icons.pause_rounded,
                  color: option.isActive
                      ? Colors.white
                      : OwnerPalette.disabledInk,
                  size: 19,
                ),
              ),
              SizedBox(width: context.spacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.name,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${option.tag == null || option.tag!.isEmpty ? '' : '${option.tag} / '}'
                      '$groupName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: context.spacing.xs),
              Switch.adaptive(
                value: option.isActive,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: busy ? null : onActiveChanged,
              ),
            ],
          ),
          SizedBox(height: context.spacing.sm),
          // Badge dan harga sejajar garis kiri kolom judul/metadata,
          // harga tetap menempel tepi kanan kartu.
          Padding(
            padding: EdgeInsets.only(left: 36 + context.spacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 3,
                  child: Wrap(
                    spacing: context.spacing.sm,
                    runSpacing: context.spacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OwnerBadge(
                        label: option.isActive ? 'Aktif' : 'Nonaktif',
                        tone: option.isActive
                            ? OwnerBadgeTone.success
                            : OwnerBadgeTone.danger,
                      ),
                      if (option.isRecommended)
                        const OwnerBadge(
                          label: 'Rekomendasi',
                          tone: OwnerBadgeTone.brand,
                        ),
                      if (stockItem != null)
                        OwnerBadge(
                          label: !stockItem!.trackStock
                              ? 'Stok bersama · Tanpa lacak'
                              : stockItem!.isOut
                              ? 'Stok bersama · Habis'
                              : 'Stok bersama · Sisa ${stockItem!.quantity}',
                          tone: !stockItem!.trackStock
                              ? OwnerBadgeTone.neutral
                              : stockItem!.isOut
                              ? OwnerBadgeTone.danger
                              : stockItem!.isLow
                              ? OwnerBadgeTone.brand
                              : OwnerBadgeTone.success,
                        ),
                    ],
                  ),
                ),
                SizedBox(width: context.spacing.sm),
                Flexible(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      option.priceDelta == 0
                          ? 'Tanpa tambahan'
                          : option.priceDelta > 0
                          ? '+${formatRupiah(option.priceDelta)}'
                          : '-${formatRupiah(-option.priceDelta)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: textTheme.titleSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.spacing.xs),
          OwnerCardActionFooter(
            dense: true,
            itemName: option.name,
            deleteTooltip: 'Hapus opsi ${option.name}',
            onEdit: busy ? null : onEdit,
            onMoveUp: busy || !canMoveUp ? null : onMoveUp,
            onMoveDown: busy || !canMoveDown ? null : onMoveDown,
            onDelete: busy ? null : onDelete,
          ),
        ],
      ),
    );
  }
}

class OwnerOptionGroupFormPage extends ConsumerStatefulWidget {
  const OwnerOptionGroupFormPage({super.key, this.groupId});

  final String? groupId;

  @override
  ConsumerState<OwnerOptionGroupFormPage> createState() =>
      _OwnerOptionGroupFormPageState();
}

class _OwnerOptionGroupFormPageState
    extends ConsumerState<OwnerOptionGroupFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _minSelect = TextEditingController(text: '0');
  final _maxSelect = TextEditingController();
  String _type = 'multi';
  bool _required = false;
  bool _initialized = false;
  bool _saving = false;
  bool _submitAttempted = false;

  @override
  void dispose() {
    for (final controller in [_name, _minSelect, _maxSelect]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initialize(OwnerSnapshot snapshot) {
    if (_initialized) return;
    _initialized = true;
    final group = widget.groupId == null
        ? null
        : snapshot.groupById(widget.groupId!);
    if (group != null) {
      _name.text = group.name;
      _type = group.type;
      _required = group.isRequired;
      _minSelect.text = '${group.minSelect}';
      _maxSelect.text = group.maxSelect?.toString() ?? '';
    }
  }

  Future<void> _save(OwnerSnapshot snapshot) async {
    if (_saving) return;
    setState(() => _submitAttempted = true);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(ownerRepositoryProvider)
          .saveOptionGroup(
            OwnerOptionGroupInput(
              id: widget.groupId,
              name: _name.text.trim(),
              type: _type,
              isRequired: _required,
              minSelect: parseOwnerInt(_minSelect.text) ?? 0,
              maxSelect: parseOwnerInt(_maxSelect.text),
            ),
          );
      invalidateOwnerData(ref);
      if (!mounted) return;
      showOwnerMessage(context, 'Grup opsi berhasil disimpan.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.ownerOptions);
      }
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
    final missing =
        snapshot != null &&
        widget.groupId != null &&
        snapshot.groupById(widget.groupId!) == null;
    return OwnerFormScaffold(
      title: widget.groupId == null ? 'Tambah Grup Opsi' : 'Ubah Grup Opsi',
      saving: _saving,
      onSave: snapshot == null || missing ? null : () => _save(snapshot),
      child: OwnerAsyncBody<OwnerSnapshot>(
        value: snapshotAsync,
        loadingLabel: 'Memuat form grup opsi…',
        errorTitle: 'Form grup opsi gagal dimuat',
        onRetry: () => ref.invalidate(ownerSnapshotProvider),
        builder: (data) {
          if (missing) {
            return const OwnerEmptyCard(
              icon: Icons.folder_outlined,
              title: 'Grup tidak ditemukan',
              message: 'Grup ini mungkin sudah dihapus.',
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
                  title: 'Informasi grup',
                  children: [
                    OwnerTextField(
                      controller: _name,
                      label: 'Nama grup',
                      hintText: 'Contoh: Level Pedas',
                      textCapitalization: TextCapitalization.words,
                      validator: (value) =>
                          ownerCatalogNameValidator(value, 'Nama grup'),
                    ),
                    ownerFieldGap(context),
                    OwnerDropdownField<String>(
                      label: 'Tipe pilihan',
                      value: _type,
                      items: const ['single', 'multi'],
                      labelFor: (value) => value == 'single'
                          ? 'Pilihan tunggal'
                          : 'Pilihan banyak',
                      onChanged: (value) {
                        if (value != null) setState(() => _type = value);
                      },
                    ),
                    SizedBox(height: context.spacing.sm),
                    OwnerSwitchTile(
                      title: 'Wajib dipilih',
                      subtitle: 'Pelanggan harus memilih opsi dari grup ini.',
                      value: _required,
                      onChanged: (value) => setState(() {
                        _required = value;
                        if (value &&
                            (parseOwnerInt(_minSelect.text) ?? 0) < 1) {
                          _minSelect.text = '1';
                        }
                      }),
                    ),
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                OwnerFormSection(
                  title: 'Batas pilihan',
                  children: [
                    OwnerTwoColumnFields(
                      first: OwnerTextField(
                        controller: _minSelect,
                        label: 'Minimum dipilih',
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          final error = ownerIntValidator(
                            value,
                            label: 'Minimum dipilih',
                            min: 0,
                          );
                          if (error != null) return error;
                          final min = parseOwnerInt(value ?? '') ?? 0;
                          if (_required && min < 1) {
                            return 'Grup wajib harus minimum 1.';
                          }
                          return null;
                        },
                      ),
                      second: OwnerTextField(
                        controller: _maxSelect,
                        label: 'Maksimum dipilih (opsional)',
                        helperText: 'Kosongkan bila tidak dibatasi.',
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          final error = ownerIntValidator(
                            value,
                            label: 'Maksimum dipilih',
                            required: false,
                            min: 1,
                          );
                          if (error != null) return error;
                          final max = parseOwnerInt(value ?? '');
                          final min = parseOwnerInt(_minSelect.text) ?? 0;
                          if (max != null && max < min) {
                            return 'Maksimum tidak boleh lebih kecil dari minimum.';
                          }
                          if (_type == 'single' && max != null && max != 1) {
                            return 'Pilihan tunggal maksimumnya harus 1.';
                          }
                          return null;
                        },
                      ),
                    ),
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

class OwnerOptionFormPage extends ConsumerStatefulWidget {
  const OwnerOptionFormPage({super.key, this.optionId});

  final String? optionId;

  @override
  ConsumerState<OwnerOptionFormPage> createState() =>
      _OwnerOptionFormPageState();
}

class _OwnerOptionFormPageState extends ConsumerState<OwnerOptionFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _priceDelta = TextEditingController(text: '0');
  final _maxQty = TextEditingController(text: '1');
  final _tag = TextEditingController();
  final _iconKey = TextEditingController();
  final _stockName = TextEditingController();
  final _stockQuantity = TextEditingController(text: '0');
  final _stockLowThreshold = TextEditingController(text: '5');
  String? _groupId;
  bool _recommended = false;
  bool _active = true;
  String _stockChoice = '__none';
  bool _trackStock = false;
  int? _expectedStockQuantity;
  bool _initialized = false;
  bool _saving = false;
  bool _submitAttempted = false;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _description,
      _priceDelta,
      _maxQty,
      _tag,
      _iconKey,
      _stockName,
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
    OwnerOption? option;
    if (widget.optionId != null) {
      for (final item in snapshot.options) {
        if (item.id == widget.optionId) option = item;
      }
    }
    if (option != null) {
      _groupId = option.groupId;
      _name.text = option.name;
      _description.text = option.description;
      _priceDelta.text = '${option.priceDelta}';
      _maxQty.text = '${option.maxQty}';
      _tag.text = option.tag ?? '';
      _iconKey.text = option.iconKey ?? '';
      _recommended = option.isRecommended;
      _active = option.isActive;
      final stock = snapshot.stockItemById(option.stockItemId);
      if (stock != null) {
        _stockChoice = stock.id;
        _stockName.text = stock.name;
        _trackStock = stock.trackStock;
        _stockQuantity.text = '${stock.quantity}';
        _stockLowThreshold.text = '${stock.lowThreshold}';
        _expectedStockQuantity = stock.quantity;
      }
    } else if (snapshot.groups.isNotEmpty) {
      _groupId = snapshot.groups.first.id;
      if (snapshot.groups.first.slug.startsWith('topping-')) {
        _stockChoice = '__create';
      }
    }
  }

  Future<void> _save(OwnerSnapshot snapshot) async {
    if (_saving) return;
    setState(() => _submitAttempted = true);
    if (!_formKey.currentState!.validate()) return;
    if (_groupId == null) {
      showOwnerMessage(context, 'Pilih grup opsi terlebih dahulu.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(ownerRepositoryProvider)
          .saveOption(
            OwnerOptionInput(
              id: widget.optionId,
              groupId: _groupId!,
              name: _name.text.trim(),
              description: _description.text.trim(),
              priceDelta: parseOwnerInt(_priceDelta.text) ?? 0,
              maxQty: parseOwnerInt(_maxQty.text) ?? 1,
              tag: _tag.text.trim(),
              iconKey: _iconKey.text.trim(),
              isRecommended: _recommended,
              isActive: _active,
              stockItemId:
                  _stockChoice == '__none' || _stockChoice == '__create'
                  ? null
                  : _stockChoice,
              updateStockLink: snapshot.stockSchemaAvailable,
              createStockItem:
                  snapshot.stockSchemaAvailable && _stockChoice == '__create',
              stockName: _stockName.text.trim().isEmpty
                  ? _name.text.trim()
                  : _stockName.text.trim(),
              trackStock:
                  snapshot.stockSchemaAvailable && _stockChoice != '__none'
                  ? _trackStock
                  : null,
              stockQuantity: parseOwnerInt(_stockQuantity.text) ?? 0,
              stockLowThreshold: parseOwnerInt(_stockLowThreshold.text) ?? 5,
              expectedStockQuantity: _expectedStockQuantity,
            ),
          );
      invalidateOwnerData(ref);
      if (!mounted) return;
      showOwnerMessage(context, 'Opsi berhasil disimpan.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.ownerOptions);
      }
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
    final missing =
        snapshot != null &&
        widget.optionId != null &&
        !snapshot.options.any((option) => option.id == widget.optionId);
    return OwnerFormScaffold(
      title: widget.optionId == null ? 'Tambah Opsi' : 'Ubah Opsi',
      saving: _saving,
      onSave: snapshot == null || missing ? null : () => _save(snapshot),
      child: OwnerAsyncBody<OwnerSnapshot>(
        value: snapshotAsync,
        loadingLabel: 'Memuat form opsi…',
        errorTitle: 'Form opsi gagal dimuat',
        onRetry: () => ref.invalidate(ownerSnapshotProvider),
        builder: (data) {
          if (missing) {
            return const OwnerEmptyCard(
              icon: Icons.tune_rounded,
              title: 'Opsi tidak ditemukan',
              message: 'Opsi ini mungkin sudah dihapus.',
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
                  title: 'Informasi opsi',
                  children: [
                    if (data.groups.isEmpty)
                      OwnerEmptyCard(
                        icon: Icons.folder_outlined,
                        title: 'Belum ada grup opsi',
                        message: 'Buat grup dulu sebelum menambah opsi.',
                        actionLabel: 'Buat Grup',
                        onAction: () =>
                            context.push(AppRoutes.ownerOptionGroupNew),
                      )
                    else
                      OwnerDropdownField<String>(
                        label: 'Grup opsi',
                        value: _groupId,
                        items: data.groups.map((g) => g.id).toList(),
                        labelFor: (id) =>
                            data.groupById(id)?.name ?? 'Grup opsi',
                        validator: (value) =>
                            value == null ? 'Grup wajib dipilih.' : null,
                        onChanged: (value) => setState(() => _groupId = value),
                      ),
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _name,
                      label: 'Nama opsi',
                      hintText: 'Contoh: Telur',
                      textCapitalization: TextCapitalization.words,
                      validator: (value) =>
                          ownerCatalogNameValidator(value, 'Nama opsi'),
                    ),
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _description,
                      label: 'Deskripsi',
                      minLines: 2,
                      maxLines: 4,
                    ),
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                OwnerFormSection(
                  title: 'Harga & aturan',
                  children: [
                    OwnerTwoColumnFields(
                      first: OwnerTextField(
                        controller: _priceDelta,
                        label: 'Tambahan harga (Rp)',
                        helperText: 'Isi 0 bila tanpa tambahan harga.',
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                        ),
                        validator: (value) =>
                            ownerIntValidator(value, label: 'Tambahan harga'),
                      ),
                      second: OwnerTextField(
                        controller: _maxQty,
                        label: 'Maksimal qty per menu',
                        keyboardType: TextInputType.number,
                        validator: (value) => ownerIntValidator(
                          value,
                          label: 'Maksimal qty',
                          min: 1,
                        ),
                      ),
                    ),
                    ownerFieldGap(context),
                    OwnerTwoColumnFields(
                      first: OwnerTextField(
                        controller: _tag,
                        label: 'Tag (opsional)',
                        hintText: 'Favorit',
                      ),
                      second: OwnerTextField(
                        controller: _iconKey,
                        label: 'Icon key (opsional)',
                        hintText: 'egg',
                      ),
                    ),
                    SizedBox(height: context.spacing.sm),
                    OwnerSwitchTile(
                      title: 'Rekomendasi',
                      value: _recommended,
                      onChanged: (value) =>
                          setState(() => _recommended = value),
                    ),
                    OwnerSwitchTile(
                      title: 'Opsi aktif',
                      subtitle: 'Opsi nonaktif tidak bisa dipilih pelanggan.',
                      value: _active,
                      onChanged: (value) => setState(() => _active = value),
                    ),
                  ],
                ),
                SizedBox(height: context.spacing.lg),
                OwnerFormSection(
                  title: 'Stok topping bersama',
                  subtitle:
                      'Tautkan topping yang sama ke satu stok, misalnya '
                      'Ceker di Prasmanan dan Topping Tambahan. Level '
                      'pedas tidak perlu dilacak.',
                  children: [
                    if (!data.stockSchemaAvailable)
                      const Text(
                        'Stok belum aktif di database. Opsi tetap bisa '
                        'disimpan; terapkan migrasi stok dulu untuk '
                        'menautkan stok topping.',
                      )
                    else ...[
                      OwnerDropdownField<String>(
                        label: 'Stok bersama',
                        value: _stockChoice,
                        items: [
                          '__none',
                          '__create',
                          ...data.stockItems.map((item) => item.id),
                        ],
                        labelFor: (value) => switch (value) {
                          '__none' => 'Tanpa stok',
                          '__create' => 'Buat stok topping baru',
                          _ =>
                            data.stockItemById(value)?.name ?? 'Stok topping',
                        },
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _stockChoice = value;
                            final stock = data.stockItemById(value);
                            if (stock != null) {
                              _stockName.text = stock.name;
                              _trackStock = stock.trackStock;
                              _stockQuantity.text = '${stock.quantity}';
                              _stockLowThreshold.text = '${stock.lowThreshold}';
                              _expectedStockQuantity = stock.quantity;
                            } else if (value == '__create') {
                              _stockName.text = _name.text.trim();
                              _trackStock = false;
                              _stockQuantity.text = '0';
                              _stockLowThreshold.text = '5';
                              _expectedStockQuantity = null;
                            }
                          });
                        },
                      ),
                      if (_stockChoice != '__none') ...[
                        SizedBox(height: context.spacing.md),
                        OwnerTextField(
                          controller: _stockName,
                          label: 'Nama stok bersama',
                          hintText: 'Contoh: Ceker',
                          validator: (value) =>
                              _stockChoice == '__create' &&
                                  (value == null || value.trim().isEmpty)
                              ? null
                              : ownerCatalogNameValidator(
                                  value,
                                  'Nama stok bersama',
                                ),
                        ),
                        SizedBox(height: context.spacing.md),
                        OwnerSwitchTile(
                          title: 'Lacak stok topping',
                          subtitle:
                              'Topping habis tidak bisa dipilih dan stok '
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
