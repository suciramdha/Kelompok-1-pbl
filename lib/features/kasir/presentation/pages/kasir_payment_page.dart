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
import '../../domain/entities/kasir_pickup_payment.dart';
import '../models/kasir_dashboard_data.dart';
import '../providers/kasir_providers.dart';
import '../widgets/kasir_bottom_nav.dart';
import '../widgets/kasir_failure_message.dart';
import '../widgets/kasir_order_card.dart';
import '../widgets/kasir_order_detail_sections.dart';
import '../widgets/owner_return_banner.dart';

const double _maxContentWidth = 600;

/// Path aset poster QRIS statis resmi merchant.
///
/// Poster ditampilkan utuh tanpa crop agar QR dan nama merchant tetap
/// terbaca saat pembeli memindainya dari layar kasir.
const String kasirStaticQrisAssetPath =
    'assets/images/qris_static_merchant.png';

enum _KasirPaymentFilter {
  all('Semua'),
  qris('Awal QRIS'),
  cash('Awal Tunai'),
  waiting('Menunggu Konfirmasi');

  const _KasirPaymentFilter(this.label);

  final String label;
}

bool kasirIsPickupPaymentOrder(PlacedOrder order) {
  return order.fulfillment == 'pickup' &&
      order.status != 'cancelled' &&
      (order.paymentStatus == 'unpaid' ||
          order.paymentStatus == 'waiting_confirmation');
}

bool _matchesFilter(_KasirPaymentFilter filter, PlacedOrder order) {
  return switch (filter) {
    _KasirPaymentFilter.all => true,
    _KasirPaymentFilter.qris => order.paymentMethod == 'qris',
    _KasirPaymentFilter.cash => order.paymentMethod == 'cash',
    _KasirPaymentFilter.waiting =>
      order.paymentStatus == 'waiting_confirmation',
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

/// Meja pembayaran pickup di outlet: QRIS statis merchant atau tunai.
class KasirPaymentPage extends ConsumerStatefulWidget {
  const KasirPaymentPage({super.key, this.initialOrderId});

  final String? initialOrderId;

  @override
  ConsumerState<KasirPaymentPage> createState() => _KasirPaymentPageState();
}

class _KasirPaymentPageState extends ConsumerState<KasirPaymentPage> {
  final _searchController = TextEditingController();
  final _cashController = TextEditingController();
  final _scrollController = ScrollController();

  String _query = '';
  _KasirPaymentFilter _filter = _KasirPaymentFilter.all;
  String? _selectedOrderId;
  KasirPickupPaymentMethod _method = KasirPickupPaymentMethod.cash;
  bool _qrisVerified = false;
  bool _submitting = false;
  String? _errorMessage;
  bool _initializedSelection = false;

  @override
  void initState() {
    super.initState();
    _selectedOrderId = widget.initialOrderId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _cashController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  int? get _cashTendered {
    final digits = _cashController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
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
      // Error tampil lewat state provider.
    }
  }

  void _onNavTap(KasirBottomNavTab tab) {
    switch (tab) {
      case KasirBottomNavTab.dashboard:
        context.go(AppRoutes.kasir);
      case KasirBottomNavTab.pesanan:
        context.go(AppRoutes.kasirOrders);
      case KasirBottomNavTab.bayar:
        if (_selectedOrderId != null) {
          setState(() => _selectedOrderId = null);
        } else {
          _scrollToTop();
        }
      case KasirBottomNavTab.riwayat:
        context.go(AppRoutes.kasirHistory);
      case KasirBottomNavTab.status:
        _showMessage('Halaman ${tab.label} belum tersedia.');
    }
  }

  List<PlacedOrder> _sourceOrders(KasirDashboardData data) {
    final seen = <String>{};
    final orders = <PlacedOrder>[
      for (final order in [...data.allOrders, ...data.todayOrders])
        if (kasirIsPickupPaymentOrder(order) && seen.add(order.id)) order,
    ];
    orders.sort((a, b) {
      final byCreated = a.createdAt.compareTo(b.createdAt);
      return byCreated != 0 ? byCreated : a.id.compareTo(b.id);
    });
    return orders;
  }

  void _selectOrder(PlacedOrder order) {
    setState(() {
      _selectedOrderId = order.id;
      _method = order.paymentMethod == 'qris'
          ? KasirPickupPaymentMethod.qrisStatic
          : KasirPickupPaymentMethod.cash;
      _qrisVerified = false;
      _errorMessage = null;
      _cashController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
  }

  void _backToList() {
    setState(() {
      _selectedOrderId = null;
      _errorMessage = null;
      _qrisVerified = false;
      _cashController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = _KasirPaymentFilter.all;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
  }

  Future<bool> _confirmDialog(PlacedOrder order) async {
    final spacing = context.spacing;
    final cashTendered = _cashTendered;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tandai pembayaran lunas?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pesanan #${order.orderNumber}'),
              SizedBox(height: spacing.xs),
              Text('Metode akhir: ${_method.label}'),
              Text('Total tagihan: ${formatRupiah(order.total)}'),
              if (_method == KasirPickupPaymentMethod.cash &&
                  cashTendered != null) ...[
                Text('Uang diterima: ${formatRupiah(cashTendered)}'),
                Text('Kembalian: ${formatRupiah(cashTendered - order.total)}'),
              ],
              if (_method == KasirPickupPaymentMethod.qrisStatic) ...[
                SizedBox(height: spacing.sm),
                const Text(
                  'Pastikan uang masuk dan nominalnya sama di aplikasi merchant.',
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Ya, Lunas'),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  Future<void> _submit(PlacedOrder order) async {
    if (_submitting) return;
    final cashTendered = _cashTendered;
    if (_method == KasirPickupPaymentMethod.qrisStatic && !_qrisVerified) {
      return;
    }
    if (_method == KasirPickupPaymentMethod.cash &&
        (cashTendered == null || cashTendered < order.total)) {
      return;
    }

    final confirmed = await _confirmDialog(order);
    if (!confirmed || !mounted || _submitting) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(kasirOrderActionsProvider)
          .confirmPickupPayment(
            order.id,
            method: _method,
            cashTendered: _method == KasirPickupPaymentMethod.cash
                ? cashTendered
                : null,
          );
      if (!mounted) return;
      ref.invalidate(kasirDashboardProvider);
      _backToList();
      _showMessage('Pembayaran pesanan ${order.orderNumber} lunas.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = kasirFailureMessage(error));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Widget _header({required bool showingDesk}) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Container(
      key: const ValueKey('kasir-payment-header'),
      padding: EdgeInsets.fromLTRB(
        spacing.margin,
        spacing.lg,
        spacing.sm,
        spacing.md,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showingDesk)
                IconButton(
                  onPressed: _submitting ? null : _backToList,
                  tooltip: 'Kembali ke daftar Bayar',
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        showingDesk ? 'Pembayaran Pickup' : 'Bayar',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      showingDesk
                          ? 'Terima QRIS statis merchant atau tunai di outlet.'
                          : 'Pesanan pickup belum lunas, paling lama menunggu dulu.',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => ref.invalidate(kasirDashboardProvider),
                tooltip: 'Sinkronkan pembayaran',
                icon: const Icon(Icons.sync_rounded),
              ),
            ],
          ),
          if (!showingDesk) ...[
            SizedBox(height: spacing.md),
            AppTextField(
              controller: _searchController,
              label: 'Cari pembayaran pickup',
              hintText: 'Nomor, nama pelanggan, atau menu',
              leadingIcon: Icons.search_rounded,
              textInputAction: TextInputAction.search,
              suffix: _query.isNotEmpty
                  ? ExcludeFocus(
                      child: IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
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
    );
  }

  Widget _filterBar(List<PlacedOrder> searched) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
    return ColoredBox(
      color: scheme.surface,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          spacing.margin,
          spacing.md,
          spacing.margin,
          0,
        ),
        child: Wrap(
          spacing: spacing.sm,
          runSpacing: spacing.sm,
          children: [
            for (final filter in _KasirPaymentFilter.values)
              AppCategoryChip(
                label: filter.label,
                count: searched
                    .where((order) => _matchesFilter(filter, order))
                    .length,
                tone: AppCategoryChipTone.primary,
                selected: _filter == filter,
                onTap: () {
                  setState(() => _filter = filter);
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _scrollToTop(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _listBody({
    required AsyncValue<KasirDashboardData> dashboard,
    required List<PlacedOrder> source,
    required List<PlacedOrder> filtered,
  }) {
    final spacing = context.spacing;
    final data = dashboard.value;

    if (data == null && dashboard.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (data == null) {
      final error = dashboard.error;
      return AppEmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Pembayaran gagal dimuat',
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
            icon: Icons.point_of_sale_rounded,
            title: 'Tidak ada pickup belum lunas',
            message: 'Pesanan pickup yang masih perlu dibayar di outlet akan tampil di halaman ini.',
          ),
        ),
      ];
    } else if (filtered.isEmpty) {
      slivers = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            icon: Icons.search_off_rounded,
            title: 'Tidak ada pembayaran yang cocok',
            message: 'Tidak ada pesanan pickup yang memenuhi pencarian atau filter ini.',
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
                child: _KasirPaymentCard(
                  order: order,
                  onPay: () => _selectOrder(order),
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
          ...slivers,
        ],
      ),
    );
  }

  Widget _deskBody(PlacedOrder order) {
    final spacing = context.spacing;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: _header(showingDesk: true)),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              spacing.margin,
              spacing.lg,
              spacing.margin,
              spacing.xl,
            ),
            sliver: SliverList.list(
              children: [
                _PaymentSummaryCard(order: order),
                SizedBox(height: spacing.lg),
                _MethodSelector(
                  method: _method,
                  enabled: !_submitting,
                  onChanged: (method) {
                    setState(() {
                      _method = method;
                      _qrisVerified = false;
                      _errorMessage = null;
                    });
                  },
                ),
                SizedBox(height: spacing.lg),
                if (_method == KasirPickupPaymentMethod.qrisStatic)
                  _QrisStaticPanel(
                    order: order,
                    verified: _qrisVerified,
                    enabled: !_submitting,
                    onVerifiedChanged: (value) {
                      setState(() => _qrisVerified = value ?? false);
                    },
                  )
                else
                  _CashPanel(
                    order: order,
                    controller: _cashController,
                    cashTendered: _cashTendered,
                    enabled: !_submitting,
                    onChanged: (_) => setState(() {}),
                    onQuickAmount: (amount) {
                      _cashController.text = '$amount';
                      _cashController.selection = TextSelection.collapsed(
                        offset: _cashController.text.length,
                      );
                      setState(() {});
                    },
                  ),
                if (_errorMessage != null) ...[
                  SizedBox(height: spacing.md),
                  Semantics(
                    liveRegion: true,
                    container: true,
                    label: 'Terjadi kesalahan. $_errorMessage',
                    excludeSemantics: true,
                    child: Text(
                      _errorMessage!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: spacing.lg),
                AppButton(
                  label: 'Tandai Lunas',
                  icon: Icons.check_circle_outline_rounded,
                  expand: true,
                  isLoading: _submitting,
                  onPressed: _canSubmit(order) ? () => _submit(order) : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _canSubmit(PlacedOrder order) {
    if (_submitting) return false;
    return switch (_method) {
      KasirPickupPaymentMethod.qrisStatic => _qrisVerified,
      KasirPickupPaymentMethod.cash =>
        _cashTendered != null && _cashTendered! >= order.total,
    };
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(kasirDashboardProvider);
    final data = dashboard.value;
    final source = data == null ? const <PlacedOrder>[] : _sourceOrders(data);

    if (!_initializedSelection && data != null) {
      _initializedSelection = true;
      final initial = source.where((order) => order.id == _selectedOrderId);
      if (initial.isNotEmpty) {
        final order = initial.first;
        _method = order.paymentMethod == 'qris'
            ? KasirPickupPaymentMethod.qrisStatic
            : KasirPickupPaymentMethod.cash;
      } else if (_selectedOrderId != null) {
        _selectedOrderId = null;
      }
    }

    PlacedOrder? selected;
    for (final order in source) {
      if (order.id == _selectedOrderId) selected = order;
    }
    final searched = [
      for (final order in source)
        if (_matchesSearch(order, _query)) order,
    ];
    final filtered = [
      for (final order in searched)
        if (_matchesFilter(_filter, order)) order,
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: selected != null
                ? _deskBody(selected)
                : Column(
                    children: [
                      _header(showingDesk: false),
                      const OwnerReturnBanner(),
                      if (data != null) _filterBar(searched),
                      Expanded(
                        child: _listBody(
                          dashboard: dashboard,
                          source: source,
                          filtered: filtered,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
      bottomNavigationBar: KasirBottomNav(
        selectedTab: KasirBottomNavTab.bayar,
        onTap: _onNavTap,
      ),
    );
  }
}

class _KasirPaymentCard extends StatelessWidget {
  const _KasirPaymentCard({
    required this.order,
    required this.onPay,
    required this.onDetail,
  });

  final PlacedOrder order;
  final VoidCallback onPay;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;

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
            Text(
              '#${order.orderNumber}',
              style: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: spacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: KasirOrderStatusPill(order: order),
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#${order.orderNumber}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SizedBox(width: spacing.sm),
                KasirOrderStatusPill(order: order),
              ],
            ),
          SizedBox(height: spacing.sm),
          Text(
            '${kasirAbsoluteTimeLabel(order.createdAt)} • ${kasirRelativeTimeLabel(order.createdAt)}',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: spacing.md),
          Text(
            kasirOrderRecipientName(order),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium,
          ),
          SizedBox(height: spacing.xs),
          Text(
            'Pickup • Awal ${kasirPaymentMethodLabel(order.paymentMethod)} • ${kasirPaymentStatusLabel(order.paymentStatus)}',
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: spacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'Total Tagihan',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(width: spacing.sm),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    formatRupiah(order.total),
                    style: AppTypography.price.copyWith(color: scheme.primary),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.md),
          AppButton(
            label: 'Bayar di Outlet',
            icon: Icons.point_of_sale_rounded,
            expand: true,
            onPressed: onPay,
          ),
          SizedBox(height: spacing.sm),
          AppButton(
            label: 'Detail Pesanan',
            icon: Icons.visibility_outlined,
            variant: AppButtonVariant.neutral,
            expand: true,
            onPressed: onDetail,
          ),
        ],
      ),
    );
  }
}

class _PaymentSummaryCard extends StatelessWidget {
  const _PaymentSummaryCard({required this.order});

  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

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
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${order.orderNumber}',
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              KasirOrderStatusPill(order: order),
            ],
          ),
          SizedBox(height: spacing.md),
          Text(kasirOrderRecipientName(order), style: textTheme.titleMedium),
          SizedBox(height: spacing.xs),
          Text(
            'Pickup • Metode awal ${kasirPaymentMethodLabel(order.paymentMethod)} • ${kasirPaymentStatusLabel(order.paymentStatus)}',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: spacing.md),
          Text(
            'Total Tagihan',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: spacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              formatRupiah(order.total),
              style: textTheme.headlineLarge?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodSelector extends StatelessWidget {
  const _MethodSelector({
    required this.method,
    required this.enabled,
    required this.onChanged,
  });

  final KasirPickupPaymentMethod method;
  final bool enabled;
  final ValueChanged<KasirPickupPaymentMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Metode pembayaran di outlet',
          key: const ValueKey('kasir-payment-method-title'),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        SizedBox(height: spacing.sm),
        SegmentedButton<KasirPickupPaymentMethod>(
          segments: const [
            ButtonSegment(
              value: KasirPickupPaymentMethod.qrisStatic,
              icon: Icon(Icons.qr_code_2_rounded),
              label: Text('QRIS statis'),
            ),
            ButtonSegment(
              value: KasirPickupPaymentMethod.cash,
              icon: Icon(Icons.payments_outlined),
              label: Text('Tunai'),
            ),
          ],
          selected: {method},
          onSelectionChanged: enabled
              ? (selection) => onChanged(selection.first)
              : null,
        ),
      ],
    );
  }
}

class _QrisStaticPanel extends StatelessWidget {
  const _QrisStaticPanel({
    required this.order,
    required this.verified,
    required this.enabled,
    required this.onVerifiedChanged,
  });

  final PlacedOrder order;
  final bool verified;
  final bool enabled;
  final ValueChanged<bool?> onVerifiedChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: context.radius.lgRadius,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'QRIS statis merchant',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          SizedBox(height: spacing.md),
          ClipRRect(
            borderRadius: context.radius.mdRadius,
            child: AspectRatio(
              // Rasio poster resmi 1130 x 1600; tampil utuh tanpa crop.
              aspectRatio: 1130 / 1600,
              child: Image.asset(
                kasirStaticQrisAssetPath,
                key: const ValueKey('qris-static-image'),
                fit: BoxFit.contain,
                semanticLabel:
                    'Poster QRIS statis resmi merchant LOKUAK LESEHAN',
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    key: const ValueKey('qris-static-image-error'),
                    color: scheme.surfaceContainerLow,
                    padding: EdgeInsets.all(spacing.lg),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          size: spacing.xl * 2,
                          color: scheme.onSurfaceVariant,
                        ),
                        SizedBox(height: spacing.md),
                        Text(
                          'Gambar QRIS statis gagal dimuat',
                          textAlign: TextAlign.center,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: spacing.xs),
                        Text(
                          'Jangan terima pembayaran QRIS dari layar ini. '
                          'Gunakan metode lain atau perbaiki aset QRIS.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(height: spacing.md),
          Text(
            'Pembeli memasukkan nominal sendiri sebesar ${formatRupiah(order.total)}.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: spacing.sm),
          Text(
            'Jangan tandai lunas dari klaim pembeli. Cek aplikasi merchant dulu.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: spacing.md),
          Material(
            color: Colors.transparent,
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: verified,
              onChanged: enabled ? onVerifiedChanged : null,
              title: const Text(
                'Uang sudah masuk dan nominalnya sama di aplikasi merchant',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CashPanel extends StatelessWidget {
  const _CashPanel({
    required this.order,
    required this.controller,
    required this.cashTendered,
    required this.enabled,
    required this.onChanged,
    required this.onQuickAmount,
  });

  final PlacedOrder order;
  final TextEditingController controller;
  final int? cashTendered;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final ValueChanged<int> onQuickAmount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final tendered = cashTendered;
    final difference = tendered == null ? null : tendered - order.total;
    final denominations = [
      for (final amount in const [10000, 20000, 50000, 100000])
        if (amount >= order.total) amount,
    ].take(3).toList();

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: context.radius.lgRadius,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pembayaran tunai',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          SizedBox(height: spacing.md),
          AppTextField(
            controller: controller,
            label: 'Uang diterima',
            hintText: 'Contoh: 50000',
            leadingIcon: Icons.payments_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            enabled: enabled,
            onChanged: onChanged,
          ),
          SizedBox(height: spacing.md),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: [
              ExcludeFocus(
                child: AppButton(
                  label: 'Uang Pas',
                  variant: AppButtonVariant.neutral,
                  onPressed: enabled ? () => onQuickAmount(order.total) : null,
                ),
              ),
              for (final amount in denominations)
                ExcludeFocus(
                  child: AppButton(
                    label: formatRupiah(amount),
                    variant: AppButtonVariant.neutral,
                    onPressed: enabled ? () => onQuickAmount(amount) : null,
                  ),
                ),
            ],
          ),
          SizedBox(height: spacing.lg),
          if (tendered == null)
            Text(
              'Masukkan uang yang diterima dari pembeli.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else if (difference! < 0)
            Semantics(
              liveRegion: true,
              child: Text(
                'Uang kurang ${formatRupiah(-difference)}.',
                style: textTheme.titleMedium?.copyWith(
                  color: scheme.error,
                  fontWeight: FontWeight.w800,
                ),
              ),
            )
          else
            Semantics(
              liveRegion: true,
              child: Text(
                'Kembalian ${formatRupiah(difference)}.',
                style: textTheme.titleMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
