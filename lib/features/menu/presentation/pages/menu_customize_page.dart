import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/constants/remote_images.dart';
import '../../../../core/ui/app_note_field.dart';
import '../../../../core/ui/app_option_card.dart';
import '../../../../core/ui/app_section_header.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../cart/presentation/models/cart_line_item.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../auth/presentation/auth_gate.dart';
import '../providers/customize_provider.dart';
import '../providers/menu_detail_provider.dart';
import '../widgets/customize_bottom_bar.dart';
import '../widgets/customize_info_section.dart';
import '../widgets/customize_spice_grid.dart';
import '../widgets/customize_toast.dart';
import '../widgets/customize_topping_row.dart';
import '../widgets/menu_hero.dart';

class MenuCustomizePage extends ConsumerStatefulWidget {
  const MenuCustomizePage({super.key, required this.id, this.editItemId});

  final String id;

  /// ID item keranjang yang sedang diedit; `null` untuk racikan baru.
  final String? editItemId;

  @override
  ConsumerState<MenuCustomizePage> createState() => _MenuCustomizePageState();
}

class _MenuCustomizePageState extends ConsumerState<MenuCustomizePage> {
  final TextEditingController _noteController = TextEditingController();
  bool _showToast = false;
  bool _hydrated = false;
  Timer? _toastTimer;

  @override
  void dispose() {
    _toastTimer?.cancel();
    _noteController.dispose();
    super.dispose();
  }

  /// Hidrasi dari item keranjang setelah detail katalog selesai dimuat.
  void _scheduleHydration() {
    if (_hydrated) return;
    _hydrated = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(customizeProvider(widget.id).notifier);
      final editId = widget.editItemId;
      if (editId == null) {
        notifier.reset();
        return;
      }
      final item = ref.read(cartProvider.notifier).itemById(editId);
      if (item == null) {
        notifier.reset();
        return;
      }
      _noteController.text = item.note ?? '';
      notifier.hydrateFromCart(
        kuahId: item.kuahId,
        spiceLevel: item.spiceLevel,
        quantities: item.toppingQuantities,
        note: item.note ?? '',
      );
    });
  }

  void _showAddedToast() {
    _toastTimer?.cancel();
    setState(() => _showToast = true);
    _toastTimer = Timer(context.motion.toast, () {
      if (!mounted) return;
      setState(() => _showToast = false);
    });
  }

  void _onQuantityChanged(String toppingId, int next) {
    final notifier = ref.read(customizeProvider(widget.id).notifier);
    final current = ref
        .read(customizeProvider(widget.id))
        .quantityOf(toppingId);
    if (next > current) {
      notifier.incrementTopping(toppingId);
    } else if (next < current) {
      notifier.decrementTopping(toppingId);
    }
  }

  Future<void> _submit() async {
    ref
        .read(customizeProvider(widget.id).notifier)
        .setNote(_noteController.text);
    final state = ref.read(customizeProvider(widget.id));
    if (!state.product.isAvailable) return;
    final validation = _validationMessage(state);
    if (validation != null) {
      _showValidation(validation);
      return;
    }
    final signedIn = await ensureAuthenticated(
      context,
      ref,
      reason: 'Masuk dulu untuk menambahkan ke keranjang.',
    );
    if (!signedIn || !mounted) return;
    final note = state.note.trim();
    final editId = widget.editItemId;
    final existing = editId == null
        ? null
        : ref.read(cartProvider.notifier).itemById(editId);
    final item = CartLineItem(
      id: editId ?? 'cart-${DateTime.now().microsecondsSinceEpoch}',
      menuId: state.product.id,
      name: state.product.name,
      imageSeed: state.product.imageSeed,
      unitPrice: state.total,
      quantity: existing?.quantity ?? 1,
      note: note.isEmpty ? null : note,
      spiceLevel: state.spiceLevel,
      kuahId: state.kuahId,
      toppingQuantities: Map<String, int>.unmodifiable(state.quantities),
      optionLines: _optionLines(state),
      canEdit: true,
      isCustomize: true,
    );
    final cart = ref.read(cartProvider.notifier);
    if (editId != null) {
      cart.updateItem(item);
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go(AppRoutes.cart);
      }
      return;
    }
    cart.addItem(item);
    _showAddedToast();
  }

  List<CartItemOptionLine> _optionLines(CustomizeState state) {
    final lines = <CartItemOptionLine>[];
    for (final option in state.product.kuahOptions) {
      if (option.id != state.kuahId) continue;
      lines.add(CartItemOptionLine(label: 'Kuah', values: [option.name]));
      break;
    }
    for (final level in state.product.spiceLevels) {
      if (level.level != state.spiceLevel) continue;
      lines.add(
        CartItemOptionLine(
          label: 'Tingkat Kepedasan',
          values: ['Level ${level.level} ${level.name}'],
        ),
      );
      break;
    }
    final toppings = <String>[];
    for (final group in state.product.toppingGroups) {
      for (final topping in group.toppings) {
        final quantity = state.quantityOf(topping.id);
        if (quantity <= 0) continue;
        toppings.add(
          quantity > 1 ? '${topping.name} ($quantity)' : topping.name,
        );
      }
    }
    if (toppings.isNotEmpty) {
      lines.add(CartItemOptionLine(label: 'Topping', values: toppings));
    }
    return lines;
  }

  String? _validationMessage(CustomizeState state) {
    if (state.kuahId == null) return 'Pilih jenis kuah seblak dulu ya.';
    if (state.spiceLevel == null) return 'Pilih tingkat kepedasan dulu ya.';
    if (state.unitCount == 0) {
      return 'Pilih minimal 1 topping prasmanan dulu ya.';
    }
    return null;
  }

  void _showValidation(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _share() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Fitur bagikan belum tersedia di prototype.'),
        ),
      );
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Widget _statusScaffold(Widget body) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kustomisasi Seblak')),
      body: body,
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(catalogMenuDetailProvider(widget.id));
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;

    if (detailAsync.hasError && !detailAsync.hasValue) {
      return _statusScaffold(
        AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Detail menu gagal dimuat',
          message: 'Periksa koneksi internet lalu coba lagi.',
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(catalogMenuDetailProvider(widget.id)),
        ),
      );
    }

    if (detailAsync.isLoading && !detailAsync.hasValue) {
      return _statusScaffold(const Center(child: CircularProgressIndicator()));
    }

    final detail = detailAsync.value;
    if (detail == null) {
      return _statusScaffold(
        AppEmptyState(
          icon: Icons.search_off_rounded,
          title: 'Menu tidak ditemukan',
          message: 'Menu ini sudah tidak tersedia di katalog.',
          actionLabel: 'Kembali ke Beranda',
          onAction: () => context.go(AppRoutes.home),
        ),
      );
    }

    final product = ref.watch(customizeModelProvider(widget.id));
    if (product == null) {
      return _statusScaffold(
        AppEmptyState(
          icon: Icons.tune_rounded,
          title: 'Kustomisasi tidak tersedia',
          message: 'Menu ini tidak punya pilihan racikan prasmanan.',
          actionLabel: 'Lihat Detail Menu',
          onAction: () => context.go(AppRoutes.menuPath(widget.id)),
        ),
      );
    }

    _scheduleHydration();
    final state = ref.watch(customizeProvider(widget.id));
    final notifier = ref.read(customizeProvider(widget.id).notifier);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: largeText ? 72 : 64,
        titleSpacing: 0,
        shape: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        leading: IconButton(
          onPressed: _back,
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Kustomisasi Seblak',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: _share,
            tooltip: 'Bagikan Racikan',
            icon: Icon(Icons.share_outlined, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.only(bottom: context.spacing.xl),
            children: [
              MenuHero(
                imageUrl: RemoteImages.hero(
                  'seblak-prasmanan',
                  width: 900,
                  height: 675,
                ),
                semanticLabel: 'Foto Seblak Prasmanan',
                badges: const [
                  MenuHeroBadge(
                    label: 'Prasmanan Spesial',
                    icon: Icons.local_fire_department_rounded,
                    emphasized: true,
                  ),
                ],
              ),
              CustomizeInfoSection(
                name: product.name,
                cookTime: product.cookTime,
                description: product.description,
              ),
              _SectionBand(),
              _Section(
                header: AppSectionHeader(
                  title: 'Pilih Jenis Kuah Seblak',
                  accent: scheme.primary,
                  badgeLabel: 'Wajib',
                  description: 'Wajib pilih 1 jenis racikan kuah',
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (
                      var index = 0;
                      index < product.kuahOptions.length;
                      index++
                    ) ...[
                      AppOptionCard(
                        title: product.kuahOptions[index].name,
                        tag: product.kuahOptions[index].tag,
                        description: product.kuahOptions[index].description,
                        trailingLabel: 'Gratis',
                        selected: state.kuahId == product.kuahOptions[index].id,
                        onTap: () =>
                            notifier.selectKuah(product.kuahOptions[index].id),
                      ),
                      if (index != product.kuahOptions.length - 1)
                        SizedBox(height: context.spacing.sm),
                    ],
                  ],
                ),
              ),
              SizedBox(height: context.spacing.xl),
              _Section(
                header: AppSectionHeader(
                  title: 'Tingkat Kepedasan (Cabe Rawit)',
                  accent: scheme.primary,
                  badgeLabel: 'Wajib',
                  description:
                      'Gilingan cabe rawit domba asli tanpa saus tiruan',
                ),
                child: CustomizeSpiceGrid(
                  levels: product.spiceLevels,
                  selectedLevel: state.spiceLevel,
                  onChanged: notifier.selectSpiceLevel,
                ),
              ),
              SizedBox(height: context.spacing.xl),
              _Section(
                header: AppSectionHeader(
                  title: 'Pilih Topping Prasmanan',
                  accent: scheme.secondary,
                  badgeLabel: 'Min. 1',
                  description:
                      'Pilih minimal 1 topping, lalu atur porsi sesukamu',
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final group in product.toppingGroups) ...[
                      _CategoryHeader(icon: group.icon, label: group.label),
                      SizedBox(height: context.spacing.sm),
                      for (
                        var index = 0;
                        index < group.toppings.length;
                        index++
                      ) ...[
                        CustomizeToppingRow(
                          topping: group.toppings[index],
                          quantity: state.quantityOf(group.toppings[index].id),
                          onQuantityChanged: (value) => _onQuantityChanged(
                            group.toppings[index].id,
                            value,
                          ),
                        ),
                        if (index != group.toppings.length - 1)
                          SizedBox(height: context.spacing.sm),
                      ],
                      SizedBox(height: context.spacing.lg),
                    ],
                  ],
                ),
              ),
              _Section(
                header: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.edit_note_rounded,
                          size: 20,
                          color: scheme.secondary,
                        ),
                        SizedBox(width: context.spacing.sm),
                        Expanded(
                          child: Text(
                            'Catatan untuk Penjual',
                            style: textTheme.headlineMedium,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: context.spacing.xs),
                    Text(
                      'Contoh: Kuah dipisah / daun bawang banyakin ya mang...',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                child: AppNoteField(
                  controller: _noteController,
                  maxLength: 120,
                ),
              ),
            ],
          ),
          Positioned(
            top: context.spacing.md,
            left: context.spacing.md,
            right: context.spacing.md,
            child: CustomizeToast(
              visible: _showToast,
              message: 'Racikan seblak ditambahkan ke keranjang!',
            ),
          ),
        ],
      ),
      bottomNavigationBar: CustomizeBottomBar(
        unitCount: state.unitCount,
        total: state.total,
        isAvailable: product.isAvailable,
        actionLabel: widget.editItemId != null
            ? 'Simpan Perubahan'
            : 'Tambah ke Keranjang',
        onSubmit: _submit,
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.header, required this.child});

  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.spacing.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          SizedBox(height: context.spacing.md),
          child,
        ],
      ),
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: scheme.secondary),
        SizedBox(width: context.spacing.xs),
        Expanded(
          child: Text(
            label,
            style: textTheme.labelMedium?.copyWith(
              color: scheme.secondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionBand extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      height: context.spacing.sm,
      margin: EdgeInsets.symmetric(vertical: context.spacing.md),
      color: scheme.surfaceContainerLow,
    );
  }
}
