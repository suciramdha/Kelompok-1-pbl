import 'package:flutter/material.dart';

import '../../app/theme/app_typography.dart';
import '../../app/theme/theme_context.dart';
import '../../core/ui/app_network_image.dart';
import '../../core/utils/rupiah.dart';
import 'app_spice_tag.dart';

/// Baris item read-only untuk kartu pesanan.
///
/// Harga rata bawah kolom teks agar sejajar dengan dasar thumbnail.
class OrderItemRow extends StatelessWidget {
  const OrderItemRow({
    super.key,
    required this.name,
    required this.quantity,
    required this.imageUrl,
    this.optionLines = const [],
    this.note,
    this.lineTotal,
    this.spiceLevel,
    this.dimmedPrice = false,
  });

  final String name;
  final int quantity;
  final String imageUrl;
  final List<({String label, String value})> optionLines;
  final String? note;
  final int? lineTotal;
  final int? spiceLevel;

  /// True untuk pesanan dibatalkan agar nominal tidak menonjol.
  final bool dimmedPrice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final noteText = note?.trim();
    final hasNote = noteText != null && noteText.isNotEmpty;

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
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(width: spacing.sm),
                      Text(
                        '${quantity}x',
                        maxLines: 1,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  for (final line in optionLines)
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
                              text: line.value,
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
                  if (hasNote)
                    Padding(
                      padding: EdgeInsets.only(top: spacing.xs),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Catatan: ',
                              style: textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            TextSpan(
                              text: noteText,
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  SizedBox(height: spacing.sm),
                  const Spacer(),
                  if (lineTotal != null)
                    Text(
                      formatRupiah(lineTotal!),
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
              child: _Thumbnail(
                name: name,
                imageUrl: imageUrl,
                spiceLevel: spiceLevel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.name,
    required this.imageUrl,
    required this.spiceLevel,
  });

  final String name;
  final String imageUrl;
  final int? spiceLevel;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final showSpiceTag =
        spiceLevel != null && MediaQuery.textScalerOf(context).scale(1) <= 1.25;

    return Stack(
      children: [
        AppNetworkImage(
          url: imageUrl,
          width: 56,
          height: 56,
          borderRadius: context.radius.mdRadius,
          semanticLabel: 'Foto $name',
        ),
        if (showSpiceTag)
          Positioned(
            top: spacing.xs,
            left: spacing.xs,
            child: AppSpiceTag(level: spiceLevel!),
          ),
      ],
    );
  }
}
