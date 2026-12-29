import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_category_chip.dart';
import '../../../../core/ui/app_text_field.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../models/kasir_dashboard_data.dart';
import '../providers/kasir_providers.dart';
import '../widgets/kasir_bottom_nav.dart';
import '../widgets/kasir_failure_message.dart';
import '../widgets/kasir_order_card.dart';
import '../widgets/owner_return_banner.dart';

const double _maxContentWidth = 600;

enum _KasirOrderFilter {
  all('Semua'),
  unpaid('Belum Bayar'),
  cooking('Dimasak'),
  ready('Siap Ambil'),
  completed('Selesai'),
  cancelled('Dibatalkan');

  const _KasirOrderFilter(this.label);

  final String label;
}

// Dimasak hanya cooking; confirmed yang sudah bayar berlabel "Menunggu
// Dimasak" pada kartu, jadi tetap ditemukan lewat Semua. Belum Bayar
// menyingkirkan yang dibatalkan karena pembayarannya tidak lagi ditagih,
// sejalan kasirCanConfirmPayment dan hitungan dashboard.
bool _matchesFilter(_KasirOrderFilter filter, PlacedOrder order) {
  return switch (filter) {
    _KasirOrderFilter.all => true,
    _KasirOrderFilter.unpaid =>
      order.status != 'cancelled' &&
          (order.paymentStatus == 'unpaid' ||
              order.paymentStatus == 'waiting_confirmation'),
    _KasirOrderFilter.cooking => order.status == 'cooking',
    _KasirOrderFilter.ready => order.status == 'ready',
    _KasirOrderFilter.completed => order.status == 'completed',
    _KasirOrderFilter.cancelled => order.status == 'cancelled',
  };
}

bool _matchesSearch(PlacedOrder order, String query) {
  final normalized = query.trim().toLowerCase().replaceAll('#', '');
  if (normalized.isEmpty) return true;
  return order.orderNumber.toLowerCase().contains(normalized) ||
      (order.customerName?.toLowerCase().contains(normalized) ?? false) ||
      order.items.any(
        (item) => item.nameSnapshot.toLowerCase().contains(normalized),
      );
}

class KasirOrdersPage extends ConsumerStatefulWidget {
  const KasirOrdersPage({super.key});

  @override
  ConsumerState<KasirOrdersPage> createState() => _KasirOrdersPageState();
}

class _KasirOrdersPageState extends ConsumerState<KasirOrdersPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _confirmingIds = <String>{};
  String _query = '';
  _KasirOrderFilter _filter = _KasirOrderFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _scrollToTop() async {
    if (!_scrollController.hasClients) return;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    await _scrollController.animateTo(
      0,
      duration: disableAnimations ? Duration.zero : context.motion.normal,
      curve: context.motion.standard,
    );
  }

  Future<void> _confirmPayment(PlacedOrder order) async {
    if (order.fulfillment == 'pickup') {
      context.push(AppRoutes.kasirPaymentPath(order.id));
      return;
    }
    if (_confirmingIds.contains(order.id)) return;
    setState(() => _confirmingIds.add(order.id));
    try {
      await ref.read(kasirOrderActionsProvider).confirmPayment(order.id);
      if (!mounted) return;
      _showMessage('Pembayaran pesanan ${order.orderNumber} dikonfirmasi.');
    } catch (error) {
      if (!mounted) return;
      _showMessage(kasirFailureMessage(error));
    } finally {
      if (mounted) {
        setState(() => _confirmingIds.remove(order.id));
      }
    }
  }

  void _openDetail(PlacedOrder order) {
    context.push(AppRoutes.kasirOrderDetailPath(order.id));
  }

  Future<void> _refresh() async {
    ref.invalidate(kasirDashboardProvider);
    try {
      await ref.read(kasirDashboardProvider.future);
    } catch (_) {
      // Error tampil lewat state provider; tarik ulang tidak perlu pesan.
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = _KasirOrderFilter.all;
    });
  }

  void _onNavTap(KasirBottomNavTab tab) {
    switch (tab) {
      case KasirBottomNavTab.dashboard:
        context.go(AppRoutes.kasir);
      case KasirBottomNavTab.pesanan:
        _scrollToTop();
      case KasirBottomNavTab.riwayat:
        context.go(AppRoutes.kasirHistory);
      case KasirBottomNavTab.bayar:
        context.go(AppRoutes.kasirPayment);
      case KasirBottomNavTab.status:
        _showMessage('Halaman ${tab.label} belum tersedia.');
    }
  }

  List<PlacedOrder> _sourceOrders(KasirDashboardData data) {
    final seen = <String>{};
    final orders = <PlacedOrder>[
      for (final order in [...data.allOrders, ...data.todayOrders])
        if (seen.add(order.id)) order,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  List<Widget> _slivers({
    required List<PlacedOrder> filtered,
    required bool hasOrders,
  }) {
    final spacing = context.spacing;

    if (!hasOrders) {
      return [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada pesanan',
            message: 'Pesanan pelanggan akan tampil di halaman ini.',
          ),
        ),
      ];
    }

    if (filtered.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            icon: Icons.search_off_rounded,
            title: 'Tidak ada pesanan yang cocok',
            message:
                'Tidak ada pesanan yang memenuhi pencarian atau filter ini.',
            actionLabel: 'Tampilkan Semua',
            onAction: _resetFilters,
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: spacing.margin),
        sliver: SliverList.builder(
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final order = filtered[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == filtered.length - 1 ? 0 : spacing.md,
              ),
              child: KasirOrderCard(
                order: order,
                onDetail: () => _openDetail(order),
                onConfirmPayment: kasirCanConfirmPayment(order)
                    ? () => _confirmPayment(order)
                    : null,
                isConfirmingPayment: _confirmingIds.contains(order.id),
              ),
            );
          },
        ),
      ),
      SliverToBoxAdapter(child: SizedBox(height: spacing.lg + spacing.xl)),
    ];
  }

  Widget _body(
    AsyncValue<KasirDashboardData> dashboard, {
    required List<PlacedOrder> source,
    required List<PlacedOrder> searched,
  }) {
    final spacing = context.spacing;
    final data = dashboard.value;

    if (data == null && dashboard.isLoading) {
      final scheme = Theme.of(context).colorScheme;
      final textTheme = Theme.of(context).textTheme;
      return Center(
        child: Padding(
          padding: EdgeInsets.all(spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: scheme.primary),
              SizedBox(height: spacing.lg),
              Semantics(
                liveRegion: true,
                label: 'Memuat daftar pesanan kasir',
                child: ExcludeSemantics(
                  child: Text(
                    'Memuat daftar pesanan kasir…',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (data == null) {
      final error = dashboard.error;
      return AppEmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Pesanan gagal dimuat',
        message: error == null
            ? 'Terjadi kesalahan. Coba lagi.'
            : kasirFailureMessage(error),
        actionLabel: 'Coba Lagi',
        onAction: () => ref.invalidate(kasirDashboardProvider),
      );
    }

    final filtered = [
      for (final order in searched)
        if (_matchesFilter(_filter, order)) order,
    ];

    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: spacing.lg)),
          ..._slivers(filtered: filtered, hasOrders: source.isNotEmpty),
        ],
      ),
    );
  }

  Widget _filterBar(List<PlacedOrder> searched) {
    final spacing = context.spacing;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: spacing.margin),
      child: Row(
        children: [
          for (final filter in _KasirOrderFilter.values) ...[
            AppCategoryChip(
              label: filter.label,
              count: searched
                  .where((order) => _matchesFilter(filter, order))
                  .length,
              tone: AppCategoryChipTone.primary,
              selected: _filter == filter,
              onTap: () => setState(() => _filter = filter),
            ),
            if (filter != _KasirOrderFilter.values.last)
              SizedBox(width: spacing.sm),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(kasirDashboardProvider);
    final data = dashboard.value;
    final source = data == null ? const <PlacedOrder>[] : _sourceOrders(data);
    final searched = [
      for (final order in source)
        if (_matchesSearch(order, _query)) order,
    ];
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.fromLTRB(
                    spacing.margin,
                    spacing.lg,
                    spacing.sm,
                    spacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    border: Border(
                      bottom: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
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
                                Semantics(
                                  header: true,
                                  child: Text(
                                    'Pesanan',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.headlineLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                SizedBox(height: spacing.xs),
                                Text(
                                  'Semua pesanan outlet, terbaru dulu.',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                ref.invalidate(kasirDashboardProvider),
                            tooltip: 'Sinkronkan pesanan',
                            icon: const Icon(Icons.sync_rounded),
                          ),
                        ],
                      ),
                      if (data != null) ...[
                        SizedBox(height: spacing.md),
                        AppTextField(
                          controller: _searchController,
                          label: 'Cari pesanan',
                          hintText: 'Nomor, nama pelanggan, atau menu',
                          leadingIcon: Icons.search_rounded,
                          textInputAction: TextInputAction.search,
                          suffix: _query.isNotEmpty
                              ? ExcludeFocus(
                                  child: IconButton(
                                    onPressed: _clearSearch,
                                    tooltip: 'Hapus pencarian',
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                                )
                              : null,
                          onChanged: (value) => setState(() => _query = value),
                        ),
                      ],
                    ],
                  ),
                ),
                const OwnerReturnBanner(),
                if (data != null) ...[
                  SizedBox(height: spacing.md),
                  _filterBar(searched),
                  SizedBox(height: spacing.md),
                ],
                Expanded(
                  child: _body(dashboard, source: source, searched: searched),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: KasirBottomNav(
        selectedTab: KasirBottomNavTab.pesanan,
        onTap: _onNavTap,
      ),
    );
  }
}
