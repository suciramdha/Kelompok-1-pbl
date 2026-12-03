import 'package:flutter/material.dart';

import '../../app/theme/theme_context.dart';

enum AppCategoryChipTone { secondary, primary }

class AppCategoryChip extends StatelessWidget {
  const AppCategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.tone = AppCategoryChipTone.secondary,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Count opsional di kanan label, mis. jumlah pesanan per filter.
  final int? count;

  /// Tone selected: `secondary` untuk kategori, `primary` untuk filter status.
  final AppCategoryChipTone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final selectedBackground = tone == AppCategoryChipTone.primary
        ? scheme.primary
        : scheme.secondaryContainer;
    final selectedForeground = tone == AppCategoryChipTone.primary
        ? scheme.onPrimary
        : scheme.onSecondaryContainer;

    return Semantics(
      button: true,
      selected: selected,
      label: count == null ? label : '$label, $count pesanan',
      excludeSemantics: true,
      child: Material(
        color: selected ? selectedBackground : scheme.surfaceContainerLow,
        borderRadius: context.radius.fullRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: context.radius.fullRadius,
          child: AnimatedContainer(
            duration: context.motion.fast,
            curve: context.motion.standard,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: context.radius.fullRadius,
              border: Border.all(
                color: selected ? selectedBackground : scheme.outlineVariant,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  style: textTheme.labelLarge?.copyWith(
                    color: selected
                        ? selectedForeground
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? (tone == AppCategoryChipTone.primary
                                ? scheme.secondaryFixed
                                : scheme.surface)
                          : scheme.surfaceContainerHigh,
                      borderRadius: context.radius.fullRadius,
                    ),
                    child: Text(
                      '$count',
                      maxLines: 1,
                      style: textTheme.labelSmall?.copyWith(
                        color: selected
                            ? (tone == AppCategoryChipTone.primary
                                  ? scheme.onSecondaryFixed
                                  : scheme.onSecondaryContainer)
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
