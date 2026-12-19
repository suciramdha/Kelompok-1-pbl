import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';

enum KasirBottomNavTab {
  dashboard(label: 'Dashboard', icon: Icons.storefront_rounded),
  pesanan(label: 'Pesanan', icon: Icons.receipt_long_outlined),
  bayar(label: 'Bayar', icon: Icons.point_of_sale_rounded),
  status(label: 'Status', icon: Icons.soup_kitchen_rounded),
  riwayat(label: 'Riwayat', icon: Icons.history_rounded);

  const KasirBottomNavTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class KasirBottomNav extends StatelessWidget {
  const KasirBottomNav({
    super.key,
    required this.selectedTab,
    required this.onTap,
  });

  final KasirBottomNavTab selectedTab;
  final ValueChanged<KasirBottomNavTab> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;

    final circleSize = spacing.xl * 2;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
        boxShadow: context.elevation.header,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.xs,
                vertical: spacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in KasirBottomNavTab.values)
                    Expanded(
                      child: _NavItem(
                        label: item.label,
                        icon: item.icon,
                        selected: item == selectedTab,
                        prominent: item == KasirBottomNavTab.bayar,
                        available:
                            item == KasirBottomNavTab.dashboard ||
                            item == KasirBottomNavTab.pesanan ||
                            item == KasirBottomNavTab.riwayat,
                        onTap: () => onTap(item),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            top: -spacing.lg,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: ExcludeSemantics(
                  child: Container(
                    width: circleSize,
                    height: circleSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: context.elevation.floating,
                    ),
                    child: Icon(
                      Icons.point_of_sale_rounded,
                      size: spacing.xl,
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.prominent,
    required this.available,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool prominent;
  final bool available;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final color = selected || prominent
        ? scheme.primary
        : scheme.onSurfaceVariant;
    final circleSize = spacing.xl * 2;

    return Semantics(
      button: true,
      selected: selected,
      label: selected
          ? '$label, halaman aktif'
          : available
          ? label
          : '$label, belum tersedia',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: context.radius.mdRadius,
          child: SizedBox(
            height: spacing.xl * 3,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (prominent)
                  ExcludeSemantics(
                    child: SizedBox(width: circleSize, height: spacing.xl),
                  )
                else
                  ExcludeSemantics(
                    child: Icon(icon, size: spacing.xl, color: color),
                  ),
                SizedBox(height: spacing.xs),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: selected || prominent
                        ? FontWeight.w700
                        : FontWeight.w600,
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
