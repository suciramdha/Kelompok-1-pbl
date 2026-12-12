import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_section_header.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../../../profile/presentation/widgets/profile_initials.dart';
import '../models/kasir_dashboard_data.dart';
import '../providers/kasir_providers.dart';
import '../widgets/kasir_failure_message.dart';
import '../widgets/kasir_order_card.dart';
import '../widgets/kasir_order_detail_sheet.dart';

const double _maxContentWidth = 600;

const _weekdayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];
const _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _formatTodayId(DateTime date) {
  return '${_weekdayNames[date.weekday - 1]}, ${date.day} '
      '${_monthNames[date.month - 1]} ${date.year}';
}

String _displayNameFromEmail(String? email) {
  if (email == null || email.trim().isEmpty) return 'Kasir';
  final local = email.split('@').first.trim();
  final parts = local
      .split(RegExp(r'[._\-+]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'Kasir';
  return parts
      .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
      .join(' ');
}

String _formatTrend(double value) {
  final formatted = value.abs().toStringAsFixed(1).replaceAll('.', ',');
  return '${value < 0 ? '-' : '+'}$formatted%';
}

/// Dashboard kasir POS: omzet hari ini, ringkasan status dapur/kasir, dan
/// antrean pesanan masuk terkini yang diperbarui lewat stream provider.
class KasirOrderBoardPage extends ConsumerStatefulWidget {
  const KasirOrderBoardPage({super.key});

  @override
  ConsumerState<KasirOrderBoardPage> createState() =>
      _KasirOrderBoardPageState();
}

class _KasirOrderBoardPageState extends ConsumerState<KasirOrderBoardPage> {
  final _scrollController = ScrollController();
  final _ordersSectionKey = GlobalKey();
  final _confirmingIds = <String>{};
  bool _isSigningOut = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _scrollToOrders() async {
    final sectionContext = _ordersSectionKey.currentContext;
    if (sectionContext == null) return;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    await Scrollable.ensureVisible(
      sectionContext,
      duration: disableAnimations ? Duration.zero : context.motion.normal,
      curve: context.motion.standard,
      alignment: 0,
    );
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

  Future<void> _openDetail(PlacedOrder order) async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => KasirOrderDetailSheet(
        order: order,
        onUpdateStatus: (status) => ref
            .read(kasirOrderActionsProvider)
            .updateOrderStatus(order.id, status),
      ),
    );
    if (updated == true && mounted) {
      _showMessage('Status pesanan diperbarui.');
    }
  }

  Future<void> _signOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal keluar. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  void _onNavTap(String label) {
    if (label == 'Dashboard') {
      _scrollToTop();
      return;
    }
    _showMessage('Halaman $label belum tersedia.');
  }

  Widget _sliverSection(Widget child, {double? topPadding}) {
    final spacing = context.spacing;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        spacing.margin,
        topPadding ?? 0,
        spacing.margin,
        0,
      ),
      sliver: SliverToBoxAdapter(child: child),
    );
  }

  List<Widget> _dataSlivers(KasirDashboardData data) {
    final spacing = context.spacing;
    final stats = data.stats;

    return [
      _sliverSection(
        _OmzetHero(stats: stats, dateLabel: _formatTodayId(DateTime.now())),
        topPadding: spacing.lg,
      ),
      _sliverSection(
        _QueueCtaBar(newOrders: stats.newOrders, onShowQueue: _scrollToOrders),
        topPadding: spacing.md,
      ),
      _sliverSection(const _StatusSectionHeader(), topPadding: spacing.xl),
      _sliverSection(_StatusGrid(stats: stats), topPadding: spacing.md),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          spacing.margin,
          spacing.xl,
          spacing.margin,
          spacing.md,
        ),
        sliver: SliverToBoxAdapter(
          key: _ordersSectionKey,
          child: _OrdersSectionHeader(
            todayOrderCount: stats.todayOrderCount,
            onShowAll: _scrollToOrders,
          ),
        ),
      ),
      if (data.todayOrders.isEmpty)
        const SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada pesanan hari ini',
            message: 'Pesanan yang masuk hari ini akan tampil di bagian ini.',
          ),
        )
      else
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: spacing.margin),
          sliver: SliverList.builder(
            itemCount: data.todayOrders.length,
            itemBuilder: (context, index) {
              final order = data.todayOrders[index];
              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == data.todayOrders.length - 1 ? 0 : spacing.md,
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

  List<Widget> _slivers(AsyncValue<KasirDashboardData> dashboard) {
    final data = dashboard.value;
    if (data != null) return _dataSlivers(data);

    if (dashboard.isLoading) {
      final scheme = Theme.of(context).colorScheme;
      final textTheme = Theme.of(context).textTheme;
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(context.spacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: scheme.primary),
                  SizedBox(height: context.spacing.lg),
                  Semantics(
                    liveRegion: true,
                    label: 'Memuat dashboard kasir',
                    child: ExcludeSemantics(
                      child: Text(
                        'Memuat dashboard kasir…',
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
          ),
        ),
      ];
    }

    final error = dashboard.error;
    return [
      SliverFillRemaining(
        hasScrollBody: false,
        child: AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Dashboard gagal dimuat',
          message: error == null
              ? 'Terjadi kesalahan. Coba lagi.'
              : kasirFailureMessage(error),
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(kasirDashboardProvider),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(kasirDashboardProvider);
    final session = ref.watch(sessionProvider);
    final displayName = _displayNameFromEmail(session?.email);
    final newOrders = dashboard.value?.stats.newOrders ?? 0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Column(
              children: [
                _KasirHeader(
                  displayName: displayName,
                  initials: profileInitials(displayName),
                  newOrders: newOrders,
                  isSigningOut: _isSigningOut,
                  onSync: () => ref.invalidate(kasirDashboardProvider),
                  onNotifications: _scrollToOrders,
                  onSignOut: _signOut,
                ),
                Expanded(
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: _slivers(dashboard),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _KasirBottomNav(onTap: _onNavTap),
    );
  }
}

class _KasirHeader extends StatelessWidget {
  const _KasirHeader({
    required this.displayName,
    required this.initials,
    required this.newOrders,
    required this.isSigningOut,
    required this.onSync,
    required this.onNotifications,
    required this.onSignOut,
  });

  final String displayName;
  final String initials;
  final int newOrders;
  final bool isSigningOut;
  final VoidCallback onSync;
  final VoidCallback onNotifications;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final statusColors = context.statusColors;
    final tileSize = spacing.xl + spacing.lg;
    final iconSize = spacing.xl;

    final onlinePill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.sm,
        vertical: spacing.xs,
      ),
      decoration: BoxDecoration(
        color: statusColors.successContainer,
        borderRadius: radius.fullRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.circle,
              size: spacing.xs,
              color: statusColors.onSuccessContainer,
            ),
          ),
          SizedBox(width: spacing.xs),
          Text(
            'ONLINE',
            style: textTheme.labelSmall?.copyWith(
              color: statusColors.onSuccessContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: EdgeInsets.fromLTRB(
        spacing.margin,
        spacing.md,
        spacing.sm,
        spacing.md,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: tileSize,
                height: tileSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: radius.lgRadius,
                ),
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.local_fire_department_rounded,
                    size: iconSize,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              SizedBox(width: spacing.sm),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: spacing.sm,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Seblak Lokuak',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        onlinePill,
                      ],
                    ),
                    SizedBox(height: spacing.xs),
                    Row(
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            Icons.storefront_outlined,
                            size: spacing.md + spacing.xs,
                            color: scheme.secondary,
                          ),
                        ),
                        SizedBox(width: spacing.xs),
                        Flexible(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Semantics(
                container: true,
                label: 'Akun kasir: $displayName',
                excludeSemantics: true,
                child: Container(
                  width: tileSize,
                  height: tileSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initials,
                    style: textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              SizedBox(width: spacing.xs),
              IconButton(
                onPressed: isSigningOut ? null : onSignOut,
                tooltip: 'Keluar dari akun',
                icon: isSigningOut
                    ? SizedBox(
                        width: iconSize,
                        height: iconSize,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.primary,
                        ),
                      )
                    : Icon(Icons.logout_rounded, size: iconSize),
              ),
            ],
          ),
          SizedBox(height: spacing.sm),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.md,
              vertical: spacing.sm,
            ),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: radius.lgRadius,
            ),
            child: Row(
              children: [
                Container(
                  width: tileSize,
                  height: tileSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primaryFixed,
                    borderRadius: radius.mdRadius,
                  ),
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.point_of_sale_rounded,
                      size: iconSize,
                      color: scheme.onPrimaryFixedVariant,
                    ),
                  ),
                ),
                SizedBox(width: spacing.sm),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kasir POS Aktif',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: spacing.xs),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              Icons.circle,
                              size: spacing.xs,
                              color: statusColors.success,
                            ),
                          ),
                          SizedBox(width: spacing.xs),
                          Flexible(
                            child: Text(
                              'Sinkron real-time',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: statusColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: spacing.sm),
                _HeaderIconTile(
                  icon: Icons.sync_rounded,
                  tooltip: 'Sinkronkan pesanan',
                  onPressed: onSync,
                  background: scheme.surfaceContainerLow,
                  foreground: scheme.onSurfaceVariant,
                ),
                SizedBox(width: spacing.sm),
                _HeaderIconTile(
                  icon: Icons.notifications_outlined,
                  tooltip: newOrders > 0
                      ? 'Notifikasi, $newOrders pesanan baru'
                      : 'Notifikasi',
                  onPressed: onNotifications,
                  background: scheme.primaryFixed,
                  foreground: scheme.onPrimaryFixedVariant,
                  badgeText: newOrders > 0
                      ? (newOrders > 99 ? '99+' : '$newOrders')
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol ikon 48dp di dalam tile lembut untuk strip status header kasir.
class _HeaderIconTile extends StatelessWidget {
  const _HeaderIconTile({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.background,
    required this.foreground,
    this.badgeText,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color background;
  final Color foreground;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final tileSize = spacing.xl * 2;

    return SizedBox(
      width: tileSize,
      height: tileSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              color: background,
              borderRadius: context.radius.mdRadius,
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(
                minWidth: tileSize,
                minHeight: tileSize,
              ),
              tooltip: tooltip,
              onPressed: onPressed,
              icon: Icon(icon, size: spacing.xl, color: foreground),
            ),
          ),
          if (badgeText != null)
            Positioned(
              top: spacing.xs,
              right: spacing.xs,
              child: ExcludeSemantics(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.xs,
                    vertical: spacing.xs,
                  ),
                  constraints: BoxConstraints(
                    minWidth: spacing.lg,
                    minHeight: spacing.lg,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    badgeText!,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OmzetHero extends StatelessWidget {
  const _OmzetHero({required this.stats, required this.dateLabel});

  final KasirDashboardStats stats;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final statusColors = context.statusColors;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final trend = stats.trendPercent;

    final amountStyle =
        (largeText ? textTheme.headlineLarge : textTheme.displayLarge)
            ?.copyWith(color: scheme.onPrimary);

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius.xlRadius,
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: context.elevation.floating,
      ),
      child: Padding(
        padding: EdgeInsets.all(spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: spacing.sm,
                  vertical: spacing.xs,
                ),
                decoration: BoxDecoration(
                  color: scheme.onPrimary.withValues(alpha: 0.18),
                  borderRadius: radius.fullRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.calendar_month_rounded,
                        size: spacing.md,
                        color: scheme.onPrimary,
                      ),
                    ),
                    SizedBox(width: spacing.xs),
                    Flexible(
                      child: Text(
                        dateLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium?.copyWith(
                          color: scheme.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: spacing.lg),
            Text(
              'TOTAL OMZET PENJUALAN HARI INI',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelMedium?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: spacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    formatRupiah(stats.omzetToday),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: amountStyle,
                  ),
                ),
                if (trend != null && stats.omzetToday != 0) ...[
                  SizedBox(width: spacing.sm),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: spacing.sm,
                      vertical: spacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.inverseSurface,
                      borderRadius: radius.fullRadius,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            trend >= 0
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            size: spacing.md,
                            color: trend >= 0
                                ? statusColors.successBright
                                : scheme.errorContainer,
                          ),
                        ),
                        SizedBox(width: spacing.xs),
                        Text(
                          _formatTrend(trend),
                          style: textTheme.labelMedium?.copyWith(
                            color: trend >= 0
                                ? statusColors.successBright
                                : scheme.onInverseSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: spacing.lg),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _GlassStat(
                      label: 'Pesanan Sukses',
                      value: '${stats.successfulNotes} Nota',
                      icon: Icons.check_circle_outline_rounded,
                      tileBackground: statusColors.successContainer,
                      tileForeground: statusColors.onSuccessContainer,
                    ),
                  ),
                  SizedBox(width: spacing.md),
                  Expanded(
                    child: _GlassStat(
                      label: 'Rata-rata Nota',
                      value: formatRupiah(stats.averageNote),
                      icon: Icons.trending_up_rounded,
                      tileBackground: scheme.secondaryContainer,
                      tileForeground: scheme.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassStat extends StatelessWidget {
  const _GlassStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.tileBackground,
    required this.tileForeground,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tileBackground;
  final Color tileForeground;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final tileSize = spacing.xl + spacing.md;

    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: scheme.onPrimary.withValues(alpha: 0.08),
        borderRadius: context.radius.lgRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: tileSize,
            height: tileSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tileBackground,
              borderRadius: context.radius.mdRadius,
            ),
            child: ExcludeSemantics(
              child: Icon(icon, size: spacing.lg, color: tileForeground),
            ),
          ),
          SizedBox(width: spacing.sm),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                SizedBox(height: spacing.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bar CTA terpisah di bawah hero: menuju section antrean pesanan terkini.
class _QueueCtaBar extends StatelessWidget {
  const _QueueCtaBar({required this.newOrders, required this.onShowQueue});

  final int newOrders;
  final VoidCallback onShowQueue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;

    return Semantics(
      button: true,
      label: 'Lihat Antrean Masuk, $newOrders pesanan baru',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius.lgRadius,
          gradient: LinearGradient(
            colors: [scheme.primary, scheme.primaryContainer],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: context.elevation.floating,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onShowQueue,
            borderRadius: radius.lgRadius,
            child: Container(
              constraints: BoxConstraints(minHeight: spacing.xl * 2),
              padding: EdgeInsets.symmetric(
                horizontal: spacing.lg,
                vertical: spacing.md,
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      size: spacing.xl,
                      color: scheme.onPrimary,
                    ),
                  ),
                  SizedBox(width: spacing.md),
                  Expanded(
                    child: Text(
                      'Lihat Antrean Masuk',
                      maxLines: largeText ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: spacing.sm),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: spacing.sm,
                      vertical: spacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.onPrimary.withValues(alpha: 0.18),
                      borderRadius: radius.fullRadius,
                    ),
                    child: Text(
                      '$newOrders Baru',
                      maxLines: 1,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: spacing.sm),
                  ExcludeSemantics(
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: spacing.xl,
                      color: scheme.onPrimary,
                    ),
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

class _StatusSectionHeader extends StatelessWidget {
  const _StatusSectionHeader();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppSectionHeader(
      title: 'Status Dapur & Kasir',
      accent: scheme.primary,
    );
  }
}

class _StatusGrid extends StatelessWidget {
  const _StatusGrid({required this.stats});

  final KasirDashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
    final statusColors = context.statusColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatusCard(
          icon: Icons.hourglass_top_rounded,
          title: 'Pesanan Masuk',
          value: '${stats.newOrders} Pesanan Baru',
          tileBackground: scheme.primary,
          tileForeground: scheme.onPrimary,
          valueColor: scheme.primary,
          accent: true,
        ),
        SizedBox(height: spacing.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatusCard(
                  icon: Icons.payments_outlined,
                  title: 'Belum Bayar',
                  value: '${stats.unpaidNotes} Nota',
                  tileBackground: scheme.tertiaryFixed,
                  tileForeground: scheme.onTertiaryFixed,
                ),
              ),
              SizedBox(width: spacing.md),
              Expanded(
                child: _StatusCard(
                  icon: Icons.soup_kitchen_rounded,
                  title: 'Di Dapur',
                  value: '${stats.cookingOrders} Pesanan',
                  tileBackground: scheme.secondaryFixed,
                  tileForeground: scheme.onSecondaryFixedVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: spacing.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatusCard(
                  icon: Icons.storefront_rounded,
                  title: 'Siap Ambil',
                  value: '${stats.readyOrders} Pesanan',
                  tileBackground: statusColors.successContainer,
                  tileForeground: statusColors.onSuccessContainer,
                ),
              ),
              SizedBox(width: spacing.md),
              Expanded(
                child: _StatusCard(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'Pesanan Selesai',
                  value: '${stats.completedOrders} Pesanan',
                  tileBackground: scheme.surfaceContainerHighest,
                  tileForeground: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.tileBackground,
    required this.tileForeground,
    this.valueColor,
    this.accent = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color tileBackground;
  final Color tileForeground;
  final Color? valueColor;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final tileSize = spacing.xl + spacing.lg;

    return Semantics(
      container: true,
      label: '$title, $value',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.all(spacing.md),
        decoration: BoxDecoration(
          color: accent ? scheme.primaryFixed : scheme.surfaceContainerLowest,
          borderRadius: radius.lgRadius,
          border: Border.all(color: scheme.outlineVariant),
          boxShadow: context.elevation.card,
        ),
        child: Row(
          children: [
            Container(
              width: tileSize,
              height: tileSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tileBackground,
                borderRadius: radius.mdRadius,
              ),
              child: ExcludeSemantics(
                child: Icon(icon, size: spacing.xl, color: tileForeground),
              ),
            ),
            SizedBox(width: spacing.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: valueColor ?? scheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            if (accent) ...[
              SizedBox(width: spacing.sm),
              ExcludeSemantics(
                child: Icon(
                  Icons.circle,
                  size: spacing.sm,
                  color: scheme.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrdersSectionHeader extends StatelessWidget {
  const _OrdersSectionHeader({
    required this.todayOrderCount,
    required this.onShowAll,
  });

  final int todayOrderCount;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    final livePill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.sm,
        vertical: spacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: context.radius.fullRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.circle,
              size: spacing.xs,
              color: scheme.onErrorContainer,
            ),
          ),
          SizedBox(width: spacing.xs),
          Text(
            'LIVE',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onErrorContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    final showAll = TextButton(
      onPressed: onShowAll,
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        padding: EdgeInsets.symmetric(horizontal: spacing.sm),
        minimumSize: Size(0, spacing.xl * 2),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: Text(
        'Semua ($todayOrderCount)',
        maxLines: 1,
        softWrap: false,
        style: textTheme.labelLarge?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: AppSectionHeader(
            title: 'Pesanan Masuk Terkini',
            accent: scheme.primary,
          ),
        ),
        SizedBox(width: spacing.sm),
        livePill,
        SizedBox(width: spacing.sm),
        showAll,
      ],
    );
  }
}

class _KasirBottomNav extends StatelessWidget {
  const _KasirBottomNav({required this.onTap});

  final ValueChanged<String> onTap;

  static const _items = <({String label, IconData icon})>[
    (label: 'Dashboard', icon: Icons.storefront_rounded),
    (label: 'Pesanan', icon: Icons.receipt_long_outlined),
    (label: 'Bayar', icon: Icons.point_of_sale_rounded),
    (label: 'Status', icon: Icons.soup_kitchen_rounded),
    (label: 'Riwayat', icon: Icons.history_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;

    final circleSize = spacing.xl * 2;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
        boxShadow: context.elevation.header,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.xs,
                vertical: spacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in _items)
                    Expanded(
                      child: _NavItem(
                        label: item.label,
                        icon: item.icon,
                        selected: item.label == 'Dashboard',
                        prominent: item.label == 'Bayar',
                        onTap: () => onTap(item.label),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            top: -spacing.lg,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: ExcludeSemantics(
                  child: Container(
                    width: circleSize,
                    height: circleSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: context.elevation.floating,
                    ),
                    child: Icon(
                      Icons.point_of_sale_rounded,
                      size: spacing.xl,
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.prominent,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool prominent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final color = selected || prominent
        ? scheme.primary
        : scheme.onSurfaceVariant;
    final circleSize = spacing.xl * 2;

    return Semantics(
      button: true,
      selected: selected,
      label: selected ? '$label, halaman aktif' : '$label, belum tersedia',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: context.radius.mdRadius,
          child: SizedBox(
            height: spacing.xl * 3,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (prominent)
                  ExcludeSemantics(
                    child: SizedBox(width: circleSize, height: spacing.xl),
                  )
                else
                  ExcludeSemantics(
                    child: Icon(icon, size: spacing.xl, color: color),
                  ),
                SizedBox(height: spacing.xs),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: selected || prominent
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
