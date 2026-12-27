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
          bool matchesText(String name, String slug) =>
              query.isEmpty ||
              name.toLowerCase().contains(query) ||
              slug.toLowerCase().contains(query);
          final options =
              snapshot.options.where((option) {
                final group = snapshot.groupById(option.groupId);
                final matchesActive = switch (_activeFilter) {
                  _OptionActiveFilter.all => true,
                  _OptionActiveFilter.active => option.isActive,
                  _OptionActiveFilter.inactive => !option.isActive,
                };
                final matchesSearch =
                    matchesText(option.name, option.slug) ||
                    (group != null && matchesText(group.name, group.slug));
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
                return matchesText(group.name, group.slug) ||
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
                hint: 'Cari grup atau opsi',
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
                    groupName:
                        snapshot.groupById(option.groupId)?.name ?? 'Grup',
                    busy: _busyIds.contains(option.id),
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
    final scheme = Theme.of(context).colorScheme;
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
                        Flexible(child: OwnerBadge(label: '$optionCount opsi')),
                      ],
                    ),
                    Text(
                      '/${group.slug} / urutan ${group.sortOrder}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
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
          Wrap(
            spacing: context.spacing.sm,
            runSpacing: context.spacing.sm,
            children: [
              AppButton(
                label: 'Ubah',
                icon: Icons.edit_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: busy ? null : onEdit,
              ),
              IconButton.outlined(
                tooltip: 'Naikkan urutan ${group.name}',
                onPressed: busy || !canMoveUp ? null : onMoveUp,
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
              IconButton.outlined(
                tooltip: 'Turunkan urutan ${group.name}',
                onPressed: busy || !canMoveDown ? null : onMoveDown,
                icon: const Icon(Icons.arrow_downward_rounded),
              ),
              AppButton(
                label: 'Hapus',
                icon: Icons.delete_outline_rounded,
                variant: AppButtonVariant.dangerTonal,
                onPressed: busy ? null : onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.groupName,
    required this.busy,
    required this.onEdit,
    required this.onActiveChanged,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDelete,
  });

  final OwnerOption option;
  final String groupName;
  final bool busy;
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            option.name,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                        ),
                        SizedBox(width: context.spacing.xs),
                        Switch.adaptive(
                          value: option.isActive,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onChanged: busy ? null : onActiveChanged,
                        ),
                      ],
                    ),
                    SizedBox(height: context.spacing.xs),
                    Text(
                      '${option.tag == null || option.tag!.isEmpty ? '' : '${option.tag} / '}'
                      '$groupName /${option.slug} / urutan ${option.sortOrder}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.25,
                      ),
                    ),
                    SizedBox(height: context.spacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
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
                            ],
                          ),
                        ),
                        SizedBox(width: context.spacing.sm),
                        Text(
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
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: context.spacing.sm),
          Wrap(
            spacing: context.spacing.sm,
            runSpacing: context.spacing.sm,
            children: [
              AppButton(
                label: 'Ubah',
                icon: Icons.edit_rounded,
                variant: AppButtonVariant.secondary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                onPressed: busy ? null : onEdit,
              ),
              IconButton.outlined(
                tooltip: 'Naikkan urutan ${option.name}',
                onPressed: busy ? null : onMoveUp,
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
              IconButton.outlined(
                tooltip: 'Turunkan urutan ${option.name}',
                onPressed: busy ? null : onMoveDown,
                icon: const Icon(Icons.arrow_downward_rounded),
              ),
              AppButton(
                label: 'Hapus',
                icon: Icons.delete_outline_rounded,
                variant: AppButtonVariant.dangerTonal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                onPressed: busy ? null : onDelete,
              ),
            ],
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
  final _slug = TextEditingController();
  final _minSelect = TextEditingController(text: '0');
  final _maxSelect = TextEditingController();
  final _sortOrder = TextEditingController(text: '0');
  String _type = 'multi';
  bool _required = false;
  bool _slugTouched = false;
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _slug,
      _minSelect,
      _maxSelect,
      _sortOrder,
    ]) {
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
      _slug.text = group.slug;
      _slugTouched = true;
      _type = group.type;
      _required = group.isRequired;
      _minSelect.text = '${group.minSelect}';
      _maxSelect.text = group.maxSelect?.toString() ?? '';
      _sortOrder.text = '${group.sortOrder}';
    } else {
      _sortOrder.text = '${(snapshot.groups.length + 1) * 10}';
    }
  }

  Future<void> _save(OwnerSnapshot snapshot) async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final slug = _slug.text.trim().toLowerCase();
    if (snapshot.groups.any(
      (group) => group.id != widget.groupId && group.slug.toLowerCase() == slug,
    )) {
      showOwnerMessage(
        context,
        'Slug sudah dipakai grup lain. Ganti slug lalu coba lagi.',
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(ownerRepositoryProvider)
          .saveOptionGroup(
            OwnerOptionGroupInput(
              id: widget.groupId,
              slug: slug,
              name: _name.text.trim(),
              type: _type,
              isRequired: _required,
              minSelect: parseOwnerInt(_minSelect.text) ?? 0,
              maxSelect: parseOwnerInt(_maxSelect.text),
              sortOrder: parseOwnerInt(_sortOrder.text) ?? 0,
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
                          ownerRequiredValidator(value, 'Nama grup'),
                      onChanged: (value) {
                        if (!_slugTouched) _slug.text = slugifyOwnerName(value);
                      },
                    ),
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _slug,
                      label: 'Slug',
                      hintText: 'level-pedas',
                      validator: ownerSlugValidator,
                      onChanged: (_) => _slugTouched = true,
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
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _sortOrder,
                      label: 'Urutan tampil',
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      validator: (value) =>
                          ownerIntValidator(value, label: 'Urutan tampil'),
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
  final _slug = TextEditingController();
  final _description = TextEditingController();
  final _priceDelta = TextEditingController(text: '0');
  final _maxQty = TextEditingController(text: '1');
  final _tag = TextEditingController();
  final _iconKey = TextEditingController();
  final _sortOrder = TextEditingController(text: '0');
  String? _groupId;
  bool _recommended = false;
  bool _active = true;
  bool _slugTouched = false;
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _slug,
      _description,
      _priceDelta,
      _maxQty,
      _tag,
      _iconKey,
      _sortOrder,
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
      _slug.text = option.slug;
      _slugTouched = true;
      _description.text = option.description;
      _priceDelta.text = '${option.priceDelta}';
      _maxQty.text = '${option.maxQty}';
      _tag.text = option.tag ?? '';
      _iconKey.text = option.iconKey ?? '';
      _sortOrder.text = '${option.sortOrder}';
      _recommended = option.isRecommended;
      _active = option.isActive;
    } else if (snapshot.groups.isNotEmpty) {
      _groupId = snapshot.groups.first.id;
      _sortOrder.text = '${(snapshot.options.length + 1) * 10}';
    }
  }

  Future<void> _save(OwnerSnapshot snapshot) async {
    if (_saving || !_formKey.currentState!.validate()) return;
    if (_groupId == null) {
      showOwnerMessage(context, 'Pilih grup opsi terlebih dahulu.');
      return;
    }
    final slug = _slug.text.trim().toLowerCase();
    if (snapshot.options.any(
      (option) =>
          option.id != widget.optionId &&
          option.groupId == _groupId &&
          option.slug.toLowerCase() == slug,
    )) {
      showOwnerMessage(
        context,
        'Slug sudah dipakai opsi lain di grup ini. Ganti slug lalu coba lagi.',
      );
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
              slug: slug,
              name: _name.text.trim(),
              description: _description.text.trim(),
              priceDelta: parseOwnerInt(_priceDelta.text) ?? 0,
              maxQty: parseOwnerInt(_maxQty.text) ?? 1,
              tag: _tag.text.trim(),
              iconKey: _iconKey.text.trim(),
              sortOrder: parseOwnerInt(_sortOrder.text) ?? 0,
              isRecommended: _recommended,
              isActive: _active,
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
                          ownerRequiredValidator(value, 'Nama opsi'),
                      onChanged: (value) {
                        if (!_slugTouched) _slug.text = slugifyOwnerName(value);
                      },
                    ),
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _slug,
                      label: 'Slug',
                      hintText: 'telur',
                      helperText: 'Unik di dalam grup yang sama.',
                      validator: ownerSlugValidator,
                      onChanged: (_) => _slugTouched = true,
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
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _sortOrder,
                      label: 'Urutan tampil',
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      validator: (value) =>
                          ownerIntValidator(value, label: 'Urutan tampil'),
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
              ],
            ),
          );
        },
      ),
    );
  }
}
