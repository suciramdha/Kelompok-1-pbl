import 'package:flutter/material.dart';

import '../../app/theme/app_typography.dart';
import '../../app/theme/theme_context.dart';
import '../../core/ui/app_badge.dart';
import '../../core/ui/app_network_image.dart';
import '../../core/ui/app_spice_level_badge.dart';
import '../../core/utils/rupiah.dart';

class AppDishGridCard extends StatelessWidget {
  const AppDishGridCard({
    super.key,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.onTap,
    this.spiceLevel,
    this.spiceLabel,
    this.isAvailable = true,
    this.stockLabel,
  });

  final String name;
  final String description;
  final int price;
  final String imageUrl;
  final VoidCallback onTap;
  final int? spiceLevel;
  final String? spiceLabel;
  final bool isAvailable;
  final String? stockLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      enabled: isAvailable,
      label: isAvailable ? 'Lihat detail $name' : 'Lihat detail $name, habis',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: context.radius.lgRadius,
          boxShadow: context.elevation.card,
        ),
        child: Material(
          color: scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: context.radius.lgRadius,
            side: BorderSide(color: context.elevation.borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isAvailable ? onTap : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1.5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppNetworkImage(url: imageUrl, semanticLabel: name),
                      if (!isAvailable)
                        const Positioned(
                          top: 8,
                          left: 8,
                          child: AppBadge(
                            label: 'Habis',
                            tone: AppBadgeTone.danger,
                          ),
                        )
                      else if (stockLabel != null)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: AppBadge(
                            label: stockLabel!,
                            tone: AppBadgeTone.secondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: isAvailable ? null : scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (spiceLabel != null && spiceLevel != null) ...[
                          const SizedBox(height: 6),
                          AppSpiceLevelBadge(
                            label: spiceLabel!,
                            level: spiceLevel!,
                          ),
                        ],
                        const Spacer(),
                        Text(
                          formatRupiah(price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.price.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ),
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
