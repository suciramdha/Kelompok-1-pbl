import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../cart/presentation/widgets/cart_section_card.dart';

/// Konfirmasi lokal setelah pengguna menekan "Saya Sudah Bayar".
///
/// Ini state mock: belum ada verifikasi pembayaran nyata.
class QrisSuccessCard extends StatelessWidget {
  const QrisSuccessCard({
    super.key,
    required this.merchantName,
    required this.amountLabel,
  });

  final String merchantName;
  final String amountLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return CartCardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_rounded, size: 36, color: scheme.primary),
            ),
          ),
          SizedBox(height: spacing.lg),
          Semantics(
            liveRegion: true,
            header: true,
            child: Text(
              'Terima kasih!',
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium,
            ),
          ),
          SizedBox(height: spacing.sm),
          Text(
            'Pembayaran QRIS sebesar $amountLabel sudah kamu konfirmasi. '
            'Warung akan memeriksa pembayaranmu lebih dulu.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: spacing.lg),
          Container(
            padding: EdgeInsets.all(spacing.md),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: context.radius.mdRadius,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Pembayaran ke',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: spacing.xs),
                Text(
                  merchantName,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: spacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        'Total pembayaran',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    SizedBox(width: spacing.sm),
                    Text(
                      amountLabel,
                      maxLines: 1,
                      style: textTheme.titleMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
