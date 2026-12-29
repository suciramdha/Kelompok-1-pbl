import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/ui/app_category_chip.dart';
import '../../../../core/ui/app_text_field.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../models/kasir_dashboard_data.dart';
import '../providers/kasir_providers.dart';
import '../widgets/kasir_bottom_nav.dart';
import '../widgets/kasir_failure_message.dart';
import '../widgets/kasir_order_card.dart';
import '../widgets/kasir_order_detail_sections.dart';
import '../widgets/owner_return_banner.dart';

const double _maxContentWidth = 600;

enum _KasirHistoryFilter {
  all('Semua'),
  completed('Selesai'),
  cancelled('Dibatalkan');

  const _KasirHistoryFilter(this.label);

  final String label;
}

bool _isHistoryOrder(PlacedOrder order) =>
    order.status == 'completed' || order.status == 'cancelled';

bool _matchesFilter(_KasirHistoryFilter filter, PlacedOrder order) {
  return switch (filter) {
    _KasirHistoryFilter.all => true,
    _KasirHistoryFilter.completed => order.status == 'completed',
    _KasirHistoryFilter.cancelled => order.status == 'cancelled',
  };
}

bool _matchesSearch(PlacedOrder order, String query) {
  final normalized = query.trim().toLowerCase().replaceAll('#', '');
  if (normalized.isEmpty) return true;
  return order.orderNumber.toLowerCase().contains(normalized) ||
      (order.customerName?.toLowerCase().contains(normalized) ?? false) ||
      kasirOrderRecipientName(order).toLowerCase().contains(normalized) ||
      order.items.any(
        (item) => item.nameSnapshot.toLowerCase().contains(normalized),
      );
}

/// Riwayat pesanan selesai dan dibatalkan untuk kasir.
class KasirHistoryPage extends ConsumerStatefulWidget {
  const KasirHistoryPage({super.key});

  @override
  ConsumerState<KasirHistoryPage> createState() => _KasirHistoryPageState();
}

class _KasirHistoryPageState extends ConsumerState<KasirHistoryPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  String _query = '';
  _KasirHistoryFilter _filter = _KasirHistoryFilter.all;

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
      _filter = _KasirHistoryFilter.all;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
  }

  void _selectFilter(_KasirHistoryFilter filter) {
    setState(() => _filter = filter);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
  }

  void _onNavTap(KasirBottomNavTab tab) {
    switch (tab) {
      case KasirBottomNavTab.dashboard:
        context.go(AppRoutes.kasir);
      case KasirBottomNavTab.pesanan:
        context.go(AppRoutes.kasirOrders);
      case KasirBottomNavTab.riwayat:
        _scrollToTop();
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
        if (_isHistoryOrder(order) && seen.add(order.id)) order,
    ];
    orders.sort((a, b) {
      final byUpdated = b.updatedAt.compareTo(a.updatedAt);
      return byUpdated != 0 ? byUpdated : b.createdAt.compareTo(a.createdAt);
    });
    return orders;
  }

  Widget _body(
    AsyncValue<KasirDashboardData> dashboard, {
    required List<PlacedOrder> source,
    required List<PlacedOrder> filtered,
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
                label: 'Memuat riwayat pesanan kasir',
                child: ExcludeSemantics(
                  child: Text(
                    'Memuat riwayat pesanan kasir…',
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
        title: 'Riwayat gagal dimuat',
        message: error == null
            ? 'Terjadi kesalahan. Coba lagi.'
            : kasirFailureMessage(error),
        actionLabel: 'Coba Lagi',
        onAction: () => ref.invalidate(kasirDashboardProvider),
      );
    }

    final List<Widget> slivers;
    if (source.isEmpty) {
      slivers = const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            icon: Icons.history_rounded,
            title: 'Belum ada riwayat',
            message: 'Pesanan yang selesai atau dibatalkan akan tampil di halaman ini.',
          ),
        ),
      ];
    } else if (filtered.isEmpty) {
      slivers = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            icon: Icons.search_off_rounded,
            title: 'Tidak ada riwayat yang cocok',
            message:
                'Tidak ada pesanan yang memenuhi pencarian atau filter ini.',
            actionLabel: 'Tampilkan Semua',
            onAction: _resetFilters,
          ),
        ),
      ];
    } else {
      slivers = [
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
                child: _KasirHistoryCard(
                  order: order,
                  onDetail: () =>
                      context.push(AppRoutes.kasirOrderDetailPath(order.id)),
                ),
              );
            },
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: spacing.lg + spacing.xl)),
      ];
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: spacing.lg)),
          if (source.isNotEmpty) ...[
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: spacing.margin),
              sliver: SliverToBoxAdapter(
                child: _KasirHistorySummary(orders: filtered),
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: spacing.md)),
          ],
          ...slivers,
        ],
      ),
    );
  }

  Widget _filterBar(List<PlacedOrder> searched) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
    return ColoredBox(
      color: scheme.surface,
      child: Padding(
        padding: EdgeInsets.only(top: spacing.md),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: spacing.margin),
          child: Row(
            children: [
              for (final filter in _KasirHistoryFilter.values) ...[
                AppCategoryChip(
                  label: filter.label,
                  count: searched
                      .where((order) => _matchesFilter(filter, order))
                      .length,
                  tone: AppCategoryChipTone.primary,
                  selected: _filter == filter,
                  onTap: () => _selectFilter(filter),
                ),
                if (filter != _KasirHistoryFilter.values.last)
                  SizedBox(width: spacing.sm),
              ],
            ],
          ),
        ),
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
    final filtered = [
      for (final order in searched)
        if (_matchesFilter(_filter, order)) order,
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
                                    'Riwayat',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.headlineLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                SizedBox(height: spacing.xs),
                                Text(
                                  'Pesanan selesai dan dibatalkan, terbaru dulu.',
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
                            tooltip: 'Sinkronkan riwayat',
                            icon: const Icon(Icons.sync_rounded),
                          ),
                        ],
                      ),
                      if (data != null) ...[
                        SizedBox(height: spacing.md),
                        AppTextField(
                          controller: _searchController,
                          label: 'Cari riwayat',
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
                if (data != null) _filterBar(searched),
                Expanded(
                  child: _body(dashboard, source: source, filtered: filtered),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: KasirBottomNav(
        selectedTab: KasirBottomNavTab.riwayat,
        onTap: _onNavTap,
      ),
    );
  }
}

class _KasirHistorySummary extends StatelessWidget {
  const _KasirHistorySummary({required this.orders});

  final List<PlacedOrder> orders;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final completed = orders.where((order) => order.status == 'completed');
    // Total lunas hanya pesanan selesai yang paid; pesanan batal tidak
    // dihitung walaupun pembayarannya pernah terkonfirmasi.
    final paidTotal = completed
        .where((order) => order.paymentStatus == 'paid')
        .fold<int>(0, (sum, order) => sum + order.total);
    final stacked =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final completedText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pesanan selesai',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        SizedBox(height: spacing.xs),
        Text(
          '${completed.length}',
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
    final paidText = Column(
      crossAxisAlignment: stacked
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          'Total lunas',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        SizedBox(height: spacing.xs),
        Text(
          formatRupiah(paidTotal),
          style: AppTypography.price.copyWith(color: scheme.primary),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: context.radius.lgRadius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: context.elevation.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stacked) ...[
            completedText,
            SizedBox(height: spacing.md),
            paidText,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: completedText),
                SizedBox(width: spacing.md),
                paidText,
              ],
            ),
          SizedBox(height: spacing.sm),
          Text(
            'Dari hasil filter ini. Total lunas hanya pesanan selesai yang sudah lunas; pesanan batal tidak dihitung.',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _KasirHistoryCard extends StatelessWidget {
  const _KasirHistoryCard({required this.order, required this.onDetail});

  final PlacedOrder order;
  final VoidCallback onDetail;

  String get _fulfillmentLabel {
    return switch (order.fulfillment) {
      'delivery' => 'Delivery',
      'pickup' => 'Pickup',
      _ => order.fulfillment,
    };
  }

  String get _paymentStatusLabel {
    return switch (order.paymentStatus) {
      'paid' => 'Lunas',
      'waiting_confirmation' => 'Menunggu konfirmasi',
      'unpaid' => 'Belum lunas',
      'refunded' => 'Dikembalikan',
      _ => kasirPaymentStatusLabel(order.paymentStatus),
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final cancelled = order.status == 'cancelled';
    final statusColor = cancelled ? scheme.error : context.statusColors.success;
    final code = order.orderNumber.isNotEmpty
        ? '#${order.orderNumber}'
        : '#${order.id}';

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: context.radius.lgRadius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: context.elevation.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              label: 'Status pesanan: ${kasirOrderStatusLabel(order)}',
              child: ExcludeSemantics(
                child: SizedBox(
                  key: ValueKey('kasir-history-status-rail-${order.id}'),
                  width: 5,
                  child: ColoredBox(color: statusColor),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  spacing.md,
                  spacing.md,
                  spacing.md,
                  spacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kasirAbsoluteTimeLabel(order.createdAt),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              SizedBox(height: spacing.xs),
                              Text(
                                kasirOrderRecipientName(order),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: spacing.xs / 2),
                              Text(
                                code,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: spacing.md),
                        Flexible(
                          child: Align(
                            alignment: Alignment.topRight,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  key: ValueKey(
                                    'kasir-history-status-${order.id}',
                                  ),
                                  kasirOrderStatusLabel(order),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: spacing.xs),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    key: ValueKey(
                                      'kasir-history-total-${order.id}',
                                    ),
                                    formatRupiah(order.total),
                                    maxLines: 1,
                                    softWrap: false,
                                    textAlign: TextAlign.end,
                                    style: AppTypography.price.copyWith(
                                      color: cancelled
                                          ? scheme.onSurfaceVariant
                                          : scheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: spacing.md),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: scheme.outlineVariant),
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.only(top: spacing.sm + 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _KasirHistoryMetadataColumn(
                                label: 'Pengambilan',
                                value: _fulfillmentLabel,
                              ),
                            ),
                            SizedBox(width: spacing.sm),
                            Expanded(
                              child: _KasirHistoryMetadataColumn(
                                label: 'Pembayaran',
                                value: kasirPaymentMethodLabel(
                                  order.paymentMethod,
                                ),
                              ),
                            ),
                            SizedBox(width: spacing.sm),
                            Expanded(
                              child: _KasirHistoryMetadataColumn(
                                label: 'Status bayar',
                                value: _paymentStatusLabel,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: spacing.md),
                    SizedBox(
                      height: 38,
                      child: AppButton(
                        label: 'Detail Pesanan',
                        icon: Icons.visibility_outlined,
                        variant: AppButtonVariant.secondary,
                        expand: true,
                        labelMaxLines: 1,
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.md,
                          vertical: spacing.xs,
                        ),
                        onPressed: onDetail,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KasirHistoryMetadataColumn extends StatelessWidget {
  const _KasirHistoryMetadataColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
        SizedBox(height: spacing.xs / 2),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
