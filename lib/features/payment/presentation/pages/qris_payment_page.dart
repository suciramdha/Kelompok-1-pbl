import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/qris/qris_generator.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../orders/presentation/providers/orders_provider.dart';
import '../providers/qris_provider.dart';
import '../widgets/qris_action_bar.dart';
import '../widgets/qris_card.dart';
import '../widgets/qris_error_state.dart';
import '../widgets/qris_loading_state.dart';
import '../widgets/qris_success_card.dart';
import '../widgets/qris_summary_card.dart';

/// Lebar maksimum konten agar tetap nyaman di handphone lebar/foldable.
const _maxContentWidth = 600.0;

/// Nama merchant terdaftar pada payload QRIS statis.
const _merchantName = 'Lokuak Lesehan';

/// Brand yang ditampilkan ke pengguna.
const _brandName = 'Seblak Lokuak';

/// Pembayaran QRIS untuk satu pesanan yang sudah dibuat di server.
///
/// Nominal QRIS berasal dari total pesanan di DB dan payload statis outlet.
/// Menekan "Saya Sudah Bayar" hanya menandai `waiting_confirmation`; lunas
/// menunggu konfirmasi kasir lewat RPC `confirm_payment`.
class QrisPaymentPage extends ConsumerStatefulWidget {
  const QrisPaymentPage({super.key, required this.orderNumber});

  /// Nomor pesanan (`SLK-...`) dari respons checkout.
  final String orderNumber;

  @override
  ConsumerState<QrisPaymentPage> createState() => _QrisPaymentPageState();
}

class _QrisPaymentPageState extends ConsumerState<QrisPaymentPage> {
  bool _claiming = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.cart);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _claimPayment() async {
    if (_claiming) return;
    final order = ref.read(placedOrderDetailProvider(widget.orderNumber)).value;
    if (order == null) return;

    setState(() => _claiming = true);
    try {
      await ref.read(orderRepositoryProvider).markPaymentClaimed(order.id);
      ref.invalidate(placedOrderDetailProvider(widget.orderNumber));
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal mengonfirmasi pembayaran. Coba lagi.');
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final detailAsync = ref.watch(
      placedOrderDetailProvider(widget.orderNumber),
    );
    final order = detailAsync.value;
    final amount = order?.total;
    final payload = ref.watch(cartProvider).value?.qrisStaticPayload;
    final claimed = order != null && order.paymentStatus != 'unpaid';

    QrisRequest? request;
    AsyncValue<QrisResult> result;
    if (detailAsync.hasError) {
      result = AsyncError<QrisResult>(
        _asQrisException(detailAsync.error!),
        detailAsync.stackTrace ?? StackTrace.current,
      );
    } else if (order == null || claimed) {
      result = const AsyncValue<QrisResult>.loading();
    } else if (payload == null || payload.isEmpty) {
      result = AsyncError<QrisResult>(
        const QrisException(QrisFailure.config, ''),
        StackTrace.current,
      );
    } else {
      request = (staticPayload: payload, amountRupiah: amount!);
      result = ref.watch(qrisResultProvider(request));
    }

    void retry() {
      final currentRequest = request;
      if (currentRequest != null) {
        ref.invalidate(qrisResultProvider(currentRequest));
      }
      ref.invalidate(placedOrderDetailProvider(widget.orderNumber));
    }

    final (content, actionBar) = _buildState(
      context,
      result,
      amount,
      claimed: claimed,
      onRetry: retry,
    );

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
          'Pembayaran QRIS',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                spacing.margin,
                spacing.lg,
                spacing.margin,
                spacing.xl,
              ),
              child: content,
            ),
          ),
        ),
      ),
      bottomNavigationBar: actionBar,
    );
  }

  (Widget, Widget?) _buildState(
    BuildContext context,
    AsyncValue<QrisResult> result,
    int? amount, {
    required bool claimed,
    required VoidCallback onRetry,
  }) {
    final spacing = context.spacing;
    // Total pesanan belum termuat bukan berarti Rp0; jangan tampilkan
    // angka yang bisa disalahbaca sebagai tagihan.
    final amountLabel = amount == null ? 'Memuat…' : formatRupiah(amount);

    if (claimed) {
      return (
        QrisSuccessCard(merchantName: _merchantName, amountLabel: amountLabel),
        QrisActionBar(
          label: 'Kembali ke Beranda',
          icon: Icons.home_rounded,
          onPressed: () => context.go(AppRoutes.home),
        ),
      );
    }

    return switch (result) {
      AsyncData(:final value) => (
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QrisSummaryCard(amountLabel: value.amountLabel),
            SizedBox(height: spacing.lg),
            QrisCard(
              merchantName: _merchantName,
              brandName: _brandName,
              amountLabel: value.amountLabel,
              imageBytes: value.pngBytes,
            ),
            SizedBox(height: spacing.md),
            Text(
              'Setelah membayar, tekan Saya Sudah Bayar.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        QrisActionBar(
          label: 'Saya Sudah Bayar',
          icon: Icons.check_circle_outline_rounded,
          onPressed: _claimPayment,
        ),
      ),
      AsyncError(:final error) => (
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QrisSummaryCard(amountLabel: amountLabel),
            SizedBox(height: spacing.lg),
            QrisErrorState(error: _asQrisException(error), onRetry: onRetry),
          ],
        ),
        null,
      ),
      _ => (
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QrisSummaryCard(amountLabel: amountLabel),
            SizedBox(height: spacing.lg),
            QrisLoadingState(amountLabel: amountLabel),
          ],
        ),
        null,
      ),
    };
  }
}

QrisException _asQrisException(Object error) {
  if (error is QrisException) return error;
  if (error is AppFailure) {
    return const QrisException(
      QrisFailure.network,
      'Koneksi bermasalah saat memuat pesanan',
    );
  }
  return const QrisException(QrisFailure.api, 'Kode QRIS tidak bisa disiapkan');
}
