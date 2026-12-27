import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../providers/kasir_providers.dart';
import '../widgets/kasir_failure_message.dart';
import '../widgets/kasir_order_audit_section.dart';
import '../widgets/kasir_order_card.dart';
import '../widgets/kasir_order_detail_sections.dart';

const _maxContentWidth = 600.0;

/// Detail satu pesanan untuk kasir: kartu status, untuk siapa, catatan,
/// kartu rincian, lalu aksi di aliran gulir — meniru ritme halaman Detail
/// Pesanan pelanggan.
class KasirOrderDetailPage extends ConsumerStatefulWidget {
  const KasirOrderDetailPage({
    super.key,
    required this.orderId,
    this.readOnly = false,
  });

  final String orderId;

  /// Mode laporan owner: detail hanya dibaca, tanpa aksi status,
  /// pembayaran, atau WhatsApp.
  final bool readOnly;

  @override
  ConsumerState<KasirOrderDetailPage> createState() =>
      _KasirOrderDetailPageState();
}

class _KasirOrderDetailPageState extends ConsumerState<KasirOrderDetailPage> {
  bool _isConfirmingPayment = false;
  bool _isUpdatingStatus = false;
  String? _errorMessage;

  bool get _isBusy => _isConfirmingPayment || _isUpdatingStatus;

  ({String label, String status})? _nextStatusAction(PlacedOrder order) {
    return switch (order.status) {
      'confirmed' => (label: 'Tandai Dimasak', status: 'cooking'),
      'cooking' when order.fulfillment == 'delivery' => (
        label: 'Tandai Diantar',
        status: 'delivering',
      ),
      'cooking' => (label: 'Tandai Siap Ambil', status: 'ready'),
      'ready' => (label: 'Tandai Selesai', status: 'completed'),
      'delivering' => (label: 'Tandai Selesai', status: 'completed'),
      _ => null,
    };
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.readOnly ? AppRoutes.ownerReports : AppRoutes.kasir);
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(kasirDashboardProvider);
    try {
      await ref.read(kasirDashboardProvider.future);
    } catch (_) {
      // Error tampil lewat state provider; tarik ulang tidak perlu pesan.
    }
  }

  Future<void> _confirmPayment(PlacedOrder order) async {
    if (order.fulfillment == 'pickup') {
      context.push(AppRoutes.kasirPaymentPath(order.id));
      return;
    }
    if (_isBusy) return;
    setState(() {
      _isConfirmingPayment = true;
      _errorMessage = null;
    });
    try {
      await ref.read(kasirOrderActionsProvider).confirmPayment(order.id);
      if (!mounted) return;
      _showMessage('Pembayaran pesanan ${order.orderNumber} dikonfirmasi.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = kasirFailureMessage(error));
    } finally {
      if (mounted) {
        setState(() => _isConfirmingPayment = false);
      }
    }
  }

  Future<void> _updateStatus(PlacedOrder order, String status) async {
    if (_isBusy) return;
    setState(() {
      _isUpdatingStatus = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(kasirOrderActionsProvider)
          .updateOrderStatus(order.id, status);
      if (!mounted) return;
      _showMessage('Status pesanan diperbarui.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = kasirFailureMessage(error));
    } finally {
      if (mounted) {
        setState(() => _isUpdatingStatus = false);
      }
    }
  }

  AppBar _appBar(BuildContext context, {String? subtitle}) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;

    return AppBar(
      toolbarHeight: largeText ? 72 : 64,
      titleSpacing: 0,
      shape: Border(
        bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      leading: IconButton(
        onPressed: _back,
        tooltip: 'Kembali',
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: subtitle == null
          ? const Text(
              'Detail Pesanan',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                header: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detail Pesanan',
                      maxLines: 1,
                      style: textTheme.titleLarge,
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(kasirOrderDetailProvider(widget.orderId));
    final order = orderAsync.value;

    if (order == null) {
      if (!orderAsync.hasValue && orderAsync.hasError) {
        final error = orderAsync.error;
        return Scaffold(
          appBar: _appBar(context),
          body: AppEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Pesanan tidak bisa dimuat',
            message: error == null
                ? 'Terjadi kesalahan. Periksa internet lalu tekan Coba Lagi.'
                : kasirFailureMessage(error),
            actionLabel: 'Coba Lagi',
            onAction: () => ref.invalidate(kasirDashboardProvider),
          ),
        );
      }
      if (orderAsync.hasValue) {
        return Scaffold(
          appBar: _appBar(context),
          body: AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Pesanan tidak ditemukan',
            message:
                'Pesanan ini tidak ada di daftar pesanan. '
                'Kembali ke daftar pesanan lalu pilih pesanan lain.',
            actionLabel: 'Kembali ke Daftar Pesanan',
            onAction: _back,
          ),
        );
      }
      return Scaffold(
        appBar: _appBar(context),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final spacing = context.spacing;
    final nextAction = _nextStatusAction(order);
    final canConfirmPayment = kasirCanConfirmPayment(order);
    final pickupCompletionBlocked =
        nextAction?.status == 'completed' &&
        order.fulfillment == 'pickup' &&
        !order.isPaid;
    final showActions =
        !widget.readOnly &&
        (nextAction != null || canConfirmPayment || _errorMessage != null);
    final orderCode = order.orderNumber.isNotEmpty
        ? '#${order.orderNumber}'
        : '#${order.id}';
    final orderNote = order.note?.trim();
    final hasOrderNote = orderNote != null && orderNote.isNotEmpty;

    return Scaffold(
      appBar: _appBar(context, subtitle: orderCode),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  spacing.margin,
                  spacing.lg,
                  spacing.margin,
                  spacing.xl,
                ),
                children: [
                  KasirOrderStatusSection(
                    order: order,
                    readOnly: widget.readOnly,
                  ),
                  SizedBox(height: spacing.lg),
                  KasirOrderCustomerSection(
                    order: order,
                    showWhatsApp: !widget.readOnly,
                  ),
                  if (hasOrderNote) ...[
                    SizedBox(height: spacing.lg),
                    KasirOrderNoteSection(note: orderNote),
                  ],
                  SizedBox(height: spacing.lg),
                  KasirOrderSummarySection(
                    order: order,
                    readOnly: widget.readOnly,
                  ),
                  if (order.status == 'completed' ||
                      order.status == 'cancelled') ...[
                    SizedBox(height: spacing.lg),
                    KasirOrderAuditSection(order: order),
                  ],
                  if (showActions) ...[
                    SizedBox(height: spacing.lg),
                    KasirOrderDetailActions(
                      nextStatusLabel: nextAction?.label,
                      onNextStatus:
                          nextAction == null || pickupCompletionBlocked
                          ? null
                          : () => _updateStatus(order, nextAction.status),
                      isUpdatingStatus: _isUpdatingStatus,
                      nextStatusBlockedMessage: pickupCompletionBlocked
                          ? 'Pesanan pickup wajib lunas sebelum ditandai Selesai. Terima pembayaran di tab Bayar dulu.'
                          : null,
                      onConfirmPayment: canConfirmPayment
                          ? () => _confirmPayment(order)
                          : null,
                      confirmPaymentLabel: order.fulfillment == 'pickup'
                          ? 'Bayar di Outlet'
                          : 'Konfirmasi Bayar',
                      isConfirmingPayment: _isConfirmingPayment,
                      errorMessage: _errorMessage,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
