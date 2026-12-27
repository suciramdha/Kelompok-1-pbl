import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../domain/entities/owner_models.dart';
import '../providers/owner_providers.dart';
import '../widgets/owner_widgets.dart';

enum _CategoryFilter { all, active, inactive }

class OwnerCategoriesPage extends ConsumerStatefulWidget {
  const OwnerCategoriesPage({super.key});

  @override
  ConsumerState<OwnerCategoriesPage> createState() =>
      _OwnerCategoriesPageState();
}

class _OwnerCategoriesPageState extends ConsumerState<OwnerCategoriesPage> {
  final _searchController = TextEditingController();
  String _query = '';
  _CategoryFilter _filter = _CategoryFilter.all;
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

  Future<void> _move(
    OwnerSnapshot snapshot,
    OwnerCategory category,
    int delta,
  ) async {
    final ordered = [...snapshot.categories]
      ..sort((a, b) {
        final bySort = a.sortOrder.compareTo(b.sortOrder);
        return bySort != 0 ? bySort : a.name.compareTo(b.name);
      });
    final index = ordered.indexWhere((item) => item.id == category.id);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= ordered.length) return;
    final moved = ordered.removeAt(index);
    ordered.insert(target, moved);
    await _run(
      category.id,
      () => ref.read(ownerRepositoryProvider).reorderCategories([
        for (final item in ordered) item.id,
      ]),
    );
  }

  Future<void> _delete(OwnerSnapshot snapshot, OwnerCategory category) async {
    final count = snapshot.menuCountForCategory(category.id);
    if (count > 0) {
      showOwnerMessage(
        context,
        'Kategori masih berisi $count menu. Pindahkan menu dulu atau '
        'nonaktifkan kategori.',
      );
      return;
    }
    final confirmed = await showOwnerConfirmDialog(
      context,
      title: 'Hapus kategori?',
      message: 'Kategori ${category.name} kosong dan akan dihapus permanen.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _run(
      category.id,
      () => ref.read(ownerRepositoryProvider).deleteCategory(category.id),
    );
    if (mounted) showOwnerMessage(context, 'Kategori berhasil dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(ownerSnapshotProvider);
    return OwnerShell(
      section: OwnerSection.categories,
      child: OwnerAsyncBody<OwnerSnapshot>(
        value: snapshotAsync,
        loadingLabel: 'Memuat kategori owner…',
        errorTitle: 'Kategori gagal dimuat',
        onRetry: () => ref.invalidate(ownerSnapshotProvider),
        builder: (snapshot) {
          final query = _query.trim().toLowerCase();
          final categories =
              snapshot.categories.where((category) {
                final matchesQuery =
                    query.isEmpty ||
                    category.name.toLowerCase().contains(query) ||
                    category.slug.toLowerCase().contains(query);
                final matchesFilter = switch (_filter) {
                  _CategoryFilter.all => true,
                  _CategoryFilter.active => category.isActive,
                  _CategoryFilter.inactive => !category.isActive,
                };
                return matchesQuery && matchesFilter;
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
                    label: 'Total kategori',
                    value: '${snapshot.categories.length}',
                    icon: Icons.category_rounded,
                  ),
                  OwnerStat(
                    label: 'Aktif',
                    value:
                        '${snapshot.categories.where((c) => c.isActive).length}',
                    icon: Icons.check_circle_rounded,
                  ),
                  OwnerStat(
                    label: 'Nonaktif',
                    value:
                        '${snapshot.categories.where((c) => !c.isActive).length}',
                    icon: Icons.pause_circle_rounded,
                  ),
                ],
              ),
              SizedBox(height: context.spacing.lg),
              OwnerSectionTitle(
                title: 'Daftar kategori',
                subtitle: 'Kategori aktif yang berisi menu tampil dinamis di Beranda.',
                action: AppButton(
                  label: 'Tambah Kategori',
                  icon: Icons.add_rounded,
                  onPressed: () => context.push(AppRoutes.ownerCategoryNew),
                ),
              ),
              SizedBox(height: context.spacing.md),
              OwnerSearchField(
                controller: _searchController,
                hint: 'Cari nama atau slug kategori',
                onChanged: (value) => setState(() => _query = value),
              ),
              SizedBox(height: context.spacing.md),
              OwnerChoiceChips<_CategoryFilter>(
                values: _CategoryFilter.values,
                selected: _filter,
                labelFor: (value) => switch (value) {
                  _CategoryFilter.all => 'Semua',
                  _CategoryFilter.active => 'Aktif',
                  _CategoryFilter.inactive => 'Nonaktif',
                },
                onSelected: (value) => setState(() => _filter = value),
              ),
              SizedBox(height: context.spacing.lg),
              if (categories.isEmpty)
                OwnerEmptyCard(
                  icon: Icons.category_outlined,
                  title: 'Tidak ada kategori yang cocok',
                  message: snapshot.categories.isEmpty
                      ? 'Buat kategori pertama untuk mengelompokkan menu.'
                      : 'Coba ubah pencarian atau filter.',
                  actionLabel: snapshot.categories.isEmpty
                      ? 'Tambah Kategori'
                      : null,
                  onAction: snapshot.categories.isEmpty
                      ? () => context.push(AppRoutes.ownerCategoryNew)
                      : null,
                )
              else
                for (var index = 0; index < categories.length; index++) ...[
                  _CategoryRow(
                    category: categories[index],
                    menuCount: snapshot.menuCountForCategory(
                      categories[index].id,
                    ),
                    busy: _busyIds.contains(categories[index].id),
                    canMoveUp: index > 0,
                    canMoveDown: index < categories.length - 1,
                    onEdit: () => context.push(
                      AppRoutes.ownerCategoryEditPath(categories[index].id),
                    ),
                    onActiveChanged: (value) => _run(
                      categories[index].id,
                      () => ref
                          .read(ownerRepositoryProvider)
                          .setCategoryActive(categories[index].id, value),
                    ),
                    onMoveUp: () => _move(snapshot, categories[index], -1),
                    onMoveDown: () => _move(snapshot, categories[index], 1),
                    onDelete: () => _delete(snapshot, categories[index]),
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

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.menuCount,
    required this.busy,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onEdit,
    required this.onActiveChanged,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDelete,
  });

  final OwnerCategory category;
  final int menuCount;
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
                  color: OwnerPalette.ink,
                  borderRadius: context.radius.mdRadius,
                ),
                child: Icon(Icons.category_rounded, color: Colors.white),
              ),
              SizedBox(width: context.spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '/${category.slug} · $menuCount menu · urutan ${category.sortOrder}',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: context.spacing.sm),
                    OwnerBadge(
                      label: category.isActive ? 'Aktif' : 'Nonaktif',
                      tone: category.isActive
                          ? OwnerBadgeTone.success
                          : OwnerBadgeTone.neutral,
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: category.isActive,
                onChanged: busy ? null : onActiveChanged,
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
                tooltip: 'Naikkan urutan ${category.name}',
                onPressed: busy || !canMoveUp ? null : onMoveUp,
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
              IconButton.outlined(
                tooltip: 'Turunkan urutan ${category.name}',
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

class OwnerCategoryFormPage extends ConsumerStatefulWidget {
  const OwnerCategoryFormPage({super.key, this.categoryId});

  final String? categoryId;

  @override
  ConsumerState<OwnerCategoryFormPage> createState() =>
      _OwnerCategoryFormPageState();
}

class _OwnerCategoryFormPageState extends ConsumerState<OwnerCategoryFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _slug = TextEditingController();
  final _sortOrder = TextEditingController(text: '0');
  bool _active = true;
  bool _slugTouched = false;
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  void _initialize(OwnerSnapshot snapshot) {
    if (_initialized) return;
    _initialized = true;
    final category = widget.categoryId == null
        ? null
        : snapshot.categoryById(widget.categoryId!);
    if (category != null) {
      _name.text = category.name;
      _slug.text = category.slug;
      _slugTouched = true;
      _sortOrder.text = '${category.sortOrder}';
      _active = category.isActive;
    } else {
      _sortOrder.text = '${(snapshot.categories.length + 1) * 10}';
    }
  }

  Future<void> _save(OwnerSnapshot snapshot) async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final slug = _slug.text.trim().toLowerCase();
    if (snapshot.categories.any(
      (category) =>
          category.id != widget.categoryId &&
          category.slug.toLowerCase() == slug,
    )) {
      showOwnerMessage(
        context,
        'Slug sudah dipakai kategori lain. Ganti slug lalu coba lagi.',
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(ownerRepositoryProvider)
          .saveCategory(
            OwnerCategoryInput(
              id: widget.categoryId,
              slug: slug,
              name: _name.text.trim(),
              sortOrder: parseOwnerInt(_sortOrder.text) ?? 0,
              isActive: _active,
            ),
          );
      invalidateOwnerData(ref);
      if (!mounted) return;
      showOwnerMessage(context, 'Kategori berhasil disimpan.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.ownerCategories);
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
        widget.categoryId != null &&
        snapshot.categoryById(widget.categoryId!) == null;
    return OwnerFormScaffold(
      title: widget.categoryId == null ? 'Tambah Kategori' : 'Ubah Kategori',
      saving: _saving,
      onSave: snapshot == null || missing ? null : () => _save(snapshot),
      child: OwnerAsyncBody<OwnerSnapshot>(
        value: snapshotAsync,
        loadingLabel: 'Memuat form kategori…',
        errorTitle: 'Form kategori gagal dimuat',
        onRetry: () => ref.invalidate(ownerSnapshotProvider),
        builder: (data) {
          if (missing) {
            return const OwnerEmptyCard(
              icon: Icons.category_outlined,
              title: 'Kategori tidak ditemukan',
              message: 'Kategori ini mungkin sudah dihapus.',
            );
          }
          return Form(
            key: _formKey,
            child: OwnerScrollBody(
              children: [
                OwnerFormSection(
                  title: 'Informasi kategori',
                  children: [
                    OwnerTextField(
                      controller: _name,
                      label: 'Nama kategori',
                      hintText: 'Contoh: Seblak',
                      textCapitalization: TextCapitalization.words,
                      validator: (value) =>
                          ownerRequiredValidator(value, 'Nama kategori'),
                      onChanged: (value) {
                        if (!_slugTouched) _slug.text = slugifyOwnerName(value);
                      },
                    ),
                    ownerFieldGap(context),
                    OwnerTextField(
                      controller: _slug,
                      label: 'Slug',
                      hintText: 'seblak',
                      validator: ownerSlugValidator,
                      onChanged: (_) => _slugTouched = true,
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
                      title: 'Kategori aktif',
                      subtitle: 'Kategori nonaktif dan menunya tidak tampil di Beranda.',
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
