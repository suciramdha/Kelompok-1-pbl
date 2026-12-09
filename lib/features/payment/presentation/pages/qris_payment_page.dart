import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/qris/qris_generator.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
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

/// Pembayaran QRIS dinamis untuk total keranjang.
///
/// State lokal `_paid` hanya penanda mock "sudah bayar"; tidak ada verifikasi
/// pembayaran, pengosongan keranjang, atau pembuatan pesanan.
class QrisPaymentPage extends ConsumerStatefulWidget {
  const QrisPaymentPage({super.key});

  @override
  ConsumerState<QrisPaymentPage> createState() => _QrisPaymentPageState();
}

class _QrisPaymentPageState extends ConsumerState<QrisPaymentPage> {
  bool _paid = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.cart);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final cartAsync = ref.watch(cartProvider);
    final amount = cartAsync.value?.total ?? 0;
    final result = cartAsync.hasValue
        ? ref.watch(qrisResultProvider(amount))
        : const AsyncValue<QrisResult>.loading();

    final (content, actionBar) = _buildState(context, result, amount);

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
    int amount,
  ) {
    final spacing = context.spacing;
    final amountLabel = formatRupiah(amount);

    void retry() => ref.invalidate(qrisResultProvider(amount));

    return switch (result) {
      AsyncData(:final value) =>
        _paid
            ? (
                QrisSuccessCard(
                  merchantName: _merchantName,
                  amountLabel: value.amountLabel,
                ),
                QrisActionBar(
                  label: 'Kembali ke Beranda',
                  icon: Icons.home_rounded,
                  onPressed: () => context.go(AppRoutes.home),
                ),
              )
            : (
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
                  onPressed: () => setState(() => _paid = true),
                ),
              ),
      AsyncError(:final error) => (
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QrisSummaryCard(amountLabel: amountLabel),
            SizedBox(height: spacing.lg),
            QrisErrorState(error: _asQrisException(error), onRetry: retry),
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
  return const QrisException(QrisFailure.api, 'Kode QRIS tidak bisa disiapkan');
}
