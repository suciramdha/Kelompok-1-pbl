import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/ui/app_category_chip.dart';
import '../../../../core/ui/app_section_header.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../models/order_record.dart';
import '../order_actions.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_card.dart';

enum _OrderFilter { all, process, completed, cancelled }

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  late final TextEditingController _searchController;
  String _query = '';
  _OrderFilter _filter = _OrderFilter.all;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matches(OrderRecord order, String query) {
    final normalized = query.toLowerCase().replaceAll('#', '');
    return order.id.toLowerCase().contains(normalized) ||
        order.dateLabel.toLowerCase().contains(normalized) ||
        order.items.any((item) => item.name.toLowerCase().contains(normalized));
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmCancel(OrderRecord order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        final refundNote = order.isPaid
            ? '\n\nPembayaran akan dikembalikan ke metode pembayaran.'
            : '';
        return AlertDialog(
          title: const Text('Batalkan pesanan?'),
          content: Text(
            'Pesanan #${order.id} akan dibatalkan. '
            'Tindakan ini tidak bisa diurungkan.$refundNote',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Kembali'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              child: const Text('Ya, Batalkan'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(ordersProvider.notifier).cancelOrder(order);
      if (!mounted) return;
      _showMessage('Pesanan dibatalkan.');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal membatalkan pesanan. Coba lagi.');
    }
  }

  void _reorder(OrderRecord order) {
    addOrderItemsToCart(ref, order);
    context.push(AppRoutes.cart);
  }

  void _openDetail(OrderRecord order) {
    context.push(AppRoutes.trackingPath(order.id));
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = _OrderFilter.all;
    });
  }

  Widget _sectionHeader({
    required String title,
    required Color accent,
    required String badgeLabel,
    required AppSectionBadgeTone badgeTone,
  }) {
    final spacing = context.spacing;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        spacing.margin,
        spacing.lg,
        spacing.margin,
        spacing.sm,
      ),
      sliver: SliverToBoxAdapter(
        child: AppSectionHeader(
          title: title,
          accent: accent,
          badgeLabel: badgeLabel,
          badgeTone: badgeTone,
        ),
      ),
    );
  }

  Widget _filterBar({required int activeCount}) {
    final spacing = context.spacing;
    return Padding(
      padding: EdgeInsets.only(bottom: spacing.xs),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: spacing.margin),
        child: Row(
          children: [
            AppCategoryChip(
              label: 'Semua',
              tone: AppCategoryChipTone.primary,
              selected: _filter == _OrderFilter.all,
              onTap: () => setState(() => _filter = _OrderFilter.all),
            ),
            SizedBox(width: spacing.sm),
            AppCategoryChip(
              label: 'Dalam Proses',
              count: activeCount,
              tone: AppCategoryChipTone.primary,
              selected: _filter == _OrderFilter.process,
              onTap: () => setState(() => _filter = _OrderFilter.process),
            ),
            SizedBox(width: spacing.sm),
            AppCategoryChip(
              label: 'Selesai',
              tone: AppCategoryChipTone.primary,
              selected: _filter == _OrderFilter.completed,
              onTap: () => setState(() => _filter = _OrderFilter.completed),
            ),
            SizedBox(width: spacing.sm),
            AppCategoryChip(
              label: 'Dibatalkan',
              tone: AppCategoryChipTone.primary,
              selected: _filter == _OrderFilter.cancelled,
              onTap: () => setState(() => _filter = _OrderFilter.cancelled),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cards(List<OrderRecord> orders, {required bool expandItems}) {
    final spacing = context.spacing;
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: spacing.margin),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final order = orders[index];
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == orders.length - 1 ? 0 : spacing.md,
            ),
            child: OrderCard(
              order: order,
              expandItems: expandItems,
              onDetail: () => _openDetail(order),
              onCancel: () => _confirmCancel(order),
              onReorder: () => _reorder(order),
              onContact: () =>
                  _showMessage('Hubungi warung belum tersedia di prototype.'),
            ),
          );
        }, childCount: orders.length),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final scheme = Theme.of(context).colorScheme;
    final ordersAsync = ref.watch(ordersProvider);
    final orders = ordersAsync.value ?? const <OrderRecord>[];
    final query = _query.trim();

    final activeOrders =
        orders.where((order) => order.isActive).toList(growable: false)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final historyOrders =
        orders.where((order) => !order.isActive).toList(growable: false)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final activeSearchBase = query.isEmpty
        ? activeOrders
        : activeOrders
              .where((order) => _matches(order, query))
              .toList(growable: false);
    final historySearchBase = query.isEmpty
        ? historyOrders
        : historyOrders
              .where((order) => _matches(order, query))
              .toList(growable: false);
    final filteredActive = switch (_filter) {
      _OrderFilter.all || _OrderFilter.process => activeSearchBase,
      _OrderFilter.completed || _OrderFilter.cancelled => const <OrderRecord>[],
    };
    final filteredHistory = switch (_filter) {
      _OrderFilter.all => historySearchBase,
      _OrderFilter.process => const <OrderRecord>[],
      _OrderFilter.completed =>
        historySearchBase
            .where((order) => order.status == OrderStatus.completed)
            .toList(growable: false),
      _OrderFilter.cancelled =>
        historySearchBase
            .where((order) => order.status == OrderStatus.cancelled)
            .toList(growable: false),
    };

    final hasOrders = orders.isNotEmpty;
    final hasResults = filteredActive.isNotEmpty || filteredHistory.isNotEmpty;

    final slivers = <Widget>[
      if (ordersAsync.value == null && ordersAsync.isLoading)
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        )
      else if (ordersAsync.value == null && ordersAsync.hasError)
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Pesanan gagal dimuat',
            message: 'Periksa koneksi internet lalu coba lagi.',
            actionLabel: 'Coba Lagi',
            onAction: () => ref.invalidate(ordersProvider),
          ),
        )
      else if (filteredActive.isNotEmpty) ...[
        _sectionHeader(
          title: 'Pesanan Sedang Diproses',
          accent: scheme.secondaryContainer,
          badgeLabel: '${filteredActive.length} Pesanan Aktif',
          badgeTone: AppSectionBadgeTone.required,
        ),
        _cards(filteredActive, expandItems: query.isNotEmpty),
      ],
      if (filteredHistory.isNotEmpty) ...[
        _sectionHeader(
          title: 'Riwayat Sebelumnya',
          accent: scheme.outlineVariant,
          badgeLabel: '${filteredHistory.length} Pesanan',
          badgeTone: AppSectionBadgeTone.optional,
        ),
        _cards(filteredHistory, expandItems: query.isNotEmpty),
      ],
      if (!hasOrders)
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada pesanan',
            message: 'Yuk pesan menu favoritmu dulu.',
            actionLabel: 'Mulai Pesan',
            onAction: () => context.go(AppRoutes.home),
          ),
        )
      else if (!hasResults)
        SliverFillRemaining(
          hasScrollBody: false,
          child: _NoResults(onReset: _resetFilters),
        )
      else
        SliverToBoxAdapter(child: SizedBox(height: spacing.xl)),
    ];

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth > 600
              ? 600.0
              : constraints.maxWidth;
          return Center(
            child: SizedBox(
              width: width,
              height: constraints.maxHeight,
              child: Column(
                children: [
                  _OrdersHeader(
                    onHelp: () => _showMessage(
                      'Pusat bantuan belum tersedia di prototype.',
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: spacing.margin),
                    child: _OrdersSearchField(
                      controller: _searchController,
                      showClear: _query.isNotEmpty,
                      onChanged: (value) => setState(() => _query = value),
                      onClear: _clearSearch,
                    ),
                  ),
                  if (hasOrders)
                    _filterBar(activeCount: activeSearchBase.length),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () =>
                          ref.read(ordersProvider.notifier).refresh(),
                      child: CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: slivers,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OrdersHeader extends StatelessWidget {
  const _OrdersHeader({required this.onHelp});

  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.margin,
        spacing.sm,
        spacing.sm,
        spacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pesanan', style: textTheme.headlineLarge),
                const SizedBox(height: 2),
                Text(
                  'Pantau pesanan aktif dan riwayatmu.',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onHelp,
            tooltip: 'Bantuan pesanan',
            icon: const Icon(Icons.help_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _OrdersSearchField extends StatelessWidget {
  const _OrdersSearchField({
    required this.controller,
    required this.showClear,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final bool showClear;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius.mdRadius;

    return Padding(
      padding: EdgeInsets.only(bottom: spacing.sm),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        autocorrect: false,
        enableSuggestions: false,
        style: textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: 'Cari menu atau nomor pesanan',
          hintStyle: textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 20,
            color: scheme.onSurfaceVariant,
          ),
          suffixIcon: showClear
              ? ExcludeFocus(
                  child: IconButton(
                    onPressed: onClear,
                    tooltip: 'Hapus pencarian',
                    icon: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              : null,
          filled: true,
          fillColor: scheme.surfaceContainerLowest,
          contentPadding: EdgeInsets.symmetric(
            horizontal: spacing.md,
            vertical: spacing.sm,
          ),
          border: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: scheme.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: scheme.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: scheme.secondaryContainer, width: 2),
          ),
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: context.radius.xlRadius,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 30,
                color: scheme.primary,
              ),
            ),
            SizedBox(height: spacing.lg),
            Text(
              'Pesanan tidak ditemukan',
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium,
            ),
            SizedBox(height: spacing.sm),
            Text(
              'Coba kata kunci lain atau reset pencarian.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: spacing.lg),
            AppButton(
              label: 'Tampilkan Semua',
              variant: AppButtonVariant.secondary,
              onPressed: onReset,
            ),
          ],
        ),
      ),
    );
  }
}
