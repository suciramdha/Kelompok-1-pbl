import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_badge.dart';
import '../../../cart/presentation/widgets/cart_section_card.dart';

/// Ringkasan nominal yang harus dibayar lewat QRIS.
class QrisSummaryCard extends StatelessWidget {
  const QrisSummaryCard({super.key, required this.amountLabel});

  /// Nominal dalam format rupiah, mis. `Rp 42.000`.
  final String amountLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return CartCardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'Total Pembayaran',
                  style: textTheme.titleMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: spacing.sm),
              const AppBadge(label: 'QRIS', tone: AppBadgeTone.brand),
            ],
          ),
          SizedBox(height: spacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              amountLabel,
              maxLines: 1,
              style: textTheme.headlineLarge?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(height: spacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.check_circle_outline_rounded,
                  size: 16,
                  color: scheme.secondary,
                ),
              ),
              SizedBox(width: spacing.xs),
              Expanded(
                child: Text(
                  'Nominal sudah terisi otomatis',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
