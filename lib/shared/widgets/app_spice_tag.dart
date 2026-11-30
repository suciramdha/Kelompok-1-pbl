import 'package:flutter/material.dart';

import '../../app/theme/theme_context.dart';

/// Pill level pedas di atas thumbnail item (Keranjang & Riwayat Pesanan).
class AppSpiceTag extends StatelessWidget {
  const AppSpiceTag({super.key, required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.spacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: context.radius.fullRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 12,
            color: scheme.onPrimary,
          ),
          const SizedBox(width: 2),
          Text(
            'Lv $level',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
