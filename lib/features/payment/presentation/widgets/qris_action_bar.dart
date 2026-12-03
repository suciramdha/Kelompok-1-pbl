import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';

/// Bar aksi bawah layar QRIS: satu CTA primary full width, aman safe area.
class QrisActionBar extends StatelessWidget {
  const QrisActionBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.only(bottom: spacing.md),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            spacing.margin,
            spacing.md,
            spacing.margin,
            0,
          ),
          child: AppButton(
            label: label,
            icon: icon,
            expand: true,
            labelMaxLines: 2,
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }
}
