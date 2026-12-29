import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../cart/presentation/widgets/cart_section_card.dart';

/// State saat kode QRIS sedang disiapkan generator.
class QrisLoadingState extends StatelessWidget {
  const QrisLoadingState({super.key, required this.amountLabel});

  final String amountLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return CartCardSurface(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.xl),
        child: Column(
          children: [
            Semantics(
              liveRegion: true,
              label: 'Menyiapkan kode QRIS',
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
            SizedBox(height: spacing.lg),
            Text(
              'Menyiapkan kode QRIS...',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: spacing.xs),
            Text(
              amountLabel == 'Memuat…'
                  ? 'Memuat total pesanan…'
                  : 'Nominal $amountLabel',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
