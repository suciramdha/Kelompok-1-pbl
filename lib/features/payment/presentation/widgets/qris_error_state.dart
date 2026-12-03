import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/qris/qris_generator.dart';
import '../../../../core/ui/app_button.dart';
import '../../../cart/presentation/widgets/cart_section_card.dart';

/// Pesan gagal menyiapkan QRIS beserta aksi coba lagi.
class QrisErrorState extends StatelessWidget {
  const QrisErrorState({super.key, required this.error, required this.onRetry});

  final QrisException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final copy = _copyFor(error);

    return CartCardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: context.radius.lgRadius,
              ),
              child: Icon(
                Icons.qr_code_2_rounded,
                size: 30,
                color: scheme.onErrorContainer,
              ),
            ),
          ),
          SizedBox(height: spacing.lg),
          Semantics(
            header: true,
            child: Text(
              copy.title,
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium,
            ),
          ),
          SizedBox(height: spacing.sm),
          Text(
            copy.message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (copy.detail != null) ...[
            SizedBox(height: spacing.md),
            Container(
              padding: EdgeInsets.all(spacing.md),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: context.radius.mdRadius,
              ),
              child: Text(
                copy.detail!,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
          SizedBox(height: spacing.lg),
          AppButton(
            label: 'Coba Lagi',
            icon: Icons.refresh_rounded,
            expand: true,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

typedef _QrisErrorCopy = ({String title, String message, String? detail});

_QrisErrorCopy _copyFor(QrisException error) {
  final message = error.message.trim();

  return switch (error.failure) {
    QrisFailure.config => (
      title: 'QRIS belum dikonfigurasi',
      message: 'Kode QRIS merchant belum tersedia. Coba lagi nanti.',
      detail: null,
    ),
    QrisFailure.network => (
      title: 'Tidak ada koneksi',
      message: 'Periksa koneksi internetmu, lalu coba lagi.',
      detail: null,
    ),
    QrisFailure.http || QrisFailure.api => (
      title: 'Generator sedang bermasalah',
      message:
          'Layanan pembuat kode QRIS sedang gangguan. Coba lagi beberapa '
          'saat lagi.',
      detail: message.isEmpty ? null : message,
    ),
    QrisFailure.invalid => (
      title: 'QRIS gagal diverifikasi',
      message:
          'Kode QRIS yang diterima tidak cocok dengan nominal pembayaranmu. '
          'Coba lagi.',
      detail: null,
    ),
  };
}
