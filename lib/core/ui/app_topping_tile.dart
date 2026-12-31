import 'package:flutter/material.dart';

import '../../app/theme/theme_context.dart';
import '../utils/rupiah.dart';

class AppToppingTile extends StatelessWidget {
  const AppToppingTile({
    super.key,
    required this.title,
    required this.description,
    required this.price,
    required this.value,
    required this.onChanged,
    this.stockLabel,
    this.enabled = true,
  });

  final String title;
  final String description;
  final int price;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? stockLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final priceLabel = '+${formatRupiah(price)}';

    final priceText = Text(
      priceLabel,
      maxLines: 1,
      style: textTheme.labelLarge?.copyWith(
        color: scheme.secondary,
        fontWeight: FontWeight.w700,
      ),
    );

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CheckBox(value: value),
        SizedBox(width: context.spacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleMedium),
              SizedBox(height: 2),
              Text(
                description,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (stockLabel != null) ...[
                const SizedBox(height: 4),
                Text(
                  stockLabel!,
                  style: textTheme.labelMedium?.copyWith(
                    color: enabled ? scheme.secondary : scheme.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!largeText) ...[SizedBox(width: context.spacing.sm), priceText],
      ],
    );

    return Semantics(
      button: true,
      checked: value,
      label:
          '$title. $description. $priceLabel${stockLabel == null ? '' : '. $stockLabel'}',
      onTap: enabled ? () => onChanged(!value) : null,
      excludeSemantics: true,
      child: Material(
        color: value ? scheme.surfaceContainer : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: context.radius.mdRadius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? () => onChanged(!value) : null,
          child: Padding(
            padding: EdgeInsets.all(context.spacing.lg),
            child: largeText
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      content,
                      SizedBox(height: context.spacing.sm),
                      Align(alignment: Alignment.centerRight, child: priceText),
                    ],
                  )
                : content,
          ),
        ),
      ),
    );
  }
}

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: context.motion.fast,
      curve: context.motion.standard,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: value
            ? scheme.secondaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: context.radius.baseRadius,
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.check_rounded,
        size: 16,
        color: value ? scheme.onSecondaryContainer : Colors.transparent,
      ),
    );
  }
}
