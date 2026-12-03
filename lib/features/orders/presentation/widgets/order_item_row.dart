import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/constants/remote_images.dart';
import '../../../../core/ui/app_network_image.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../../shared/widgets/app_spice_tag.dart';
import '../models/order_record.dart';

/// Baris item read-only untuk kartu riwayat Pesanan dan Detail Pesanan.
///
/// Harga rata bawah kolom teks agar sejajar dengan dasar thumbnail.
class OrderItemRow extends StatelessWidget {
  const OrderItemRow({super.key, required this.item, this.dimmedPrice = false});

  final OrderItem item;

  /// True untuk pesanan dibatalkan agar nominal tidak menonjol.
  final bool dimmedPrice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: context.radius.mdRadius,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(width: spacing.sm),
                      Text(
                        '${item.quantity}x',
                        maxLines: 1,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  for (final line in item.optionLines)
                    Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${line.label}: ',
                              style: textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            TextSpan(
                              text: line.valueText,
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (item.note != null)
                    Padding(
                      padding: EdgeInsets.only(top: spacing.xs),
                      child: Text(
                        '"${item.note}"',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  SizedBox(height: spacing.sm),
                  const Spacer(),
                  Text(
                    formatRupiah(item.lineTotal),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.price.copyWith(
                      color: dimmedPrice
                          ? scheme.onSurfaceVariant
                          : scheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: spacing.sm),
            Align(
              alignment: Alignment.topCenter,
              child: _Thumbnail(item: item),
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.item});

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final spiceLevel = item.spiceLevel;
    final showSpiceTag =
        spiceLevel != null && MediaQuery.textScalerOf(context).scale(1) <= 1.25;

    return Stack(
      children: [
        AppNetworkImage(
          url: RemoteImages.dish(item.imageSeed, width: 200, height: 200),
          width: 56,
          height: 56,
          borderRadius: context.radius.mdRadius,
          semanticLabel: 'Foto ${item.name}',
        ),
        if (showSpiceTag)
          Positioned(
            top: spacing.xs,
            left: spacing.xs,
            child: AppSpiceTag(level: spiceLevel),
          ),
      ],
    );
  }
}
