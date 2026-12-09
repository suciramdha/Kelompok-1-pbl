import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../providers/cart_provider.dart';
import 'cart_section_card.dart';

/// Section opsi pengambilan: delivery atau pick up (single-select).
class CartFulfillmentCard extends StatelessWidget {
  const CartFulfillmentCard({
    super.key,
    required this.mode,
    required this.onChanged,
    this.deliveryEnabled = false,
  });

  final FulfillmentMode mode;
  final ValueChanged<FulfillmentMode> onChanged;

  /// Pilot pickup-only: delivery tampil nonaktif dengan keterangan.
  final bool deliveryEnabled;

  @override
  Widget build(BuildContext context) {
    final gap = context.spacing.sm;
    final width = MediaQuery.sizeOf(context).width;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final stacked = width < 360 || largeText;

    final delivery = _FulfillmentTile(
      icon: Icons.delivery_dining_rounded,
      title: 'Delivery',
      subtitle: deliveryEnabled
          ? 'Diantar ke Alamat'
          : 'Delivery belum tersedia',
      selected: deliveryEnabled && mode == FulfillmentMode.delivery,
      enabled: deliveryEnabled,
      onTap: deliveryEnabled ? () => onChanged(FulfillmentMode.delivery) : null,
    );
    final pickup = _FulfillmentTile(
      icon: Icons.storefront_rounded,
      title: 'Pick Up',
      subtitle: 'Ambil Sendiri di Outlet',
      selected: mode == FulfillmentMode.pickup,
      onTap: () => onChanged(FulfillmentMode.pickup),
    );

    return CartSectionCard(
      icon: Icons.delivery_dining_rounded,
      title: 'Opsi Pengambilan',
      gap: gap,
      trailing: _StatusPill(mode: mode),
      children: [
        if (stacked)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              delivery,
              SizedBox(height: gap),
              pickup,
            ],
          )
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: delivery),
                SizedBox(width: gap),
                Expanded(child: pickup),
              ],
            ),
          ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.mode});

  final FulfillmentMode mode;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final label = switch (mode) {
      FulfillmentMode.none => 'Pilih Salah Satu',
      FulfillmentMode.delivery => 'Delivery',
      FulfillmentMode.pickup => 'Pick Up',
    };
    final background = switch (mode) {
      FulfillmentMode.none => scheme.surfaceContainer,
      FulfillmentMode.delivery => scheme.primary,
      FulfillmentMode.pickup => scheme.secondaryFixed,
    };
    final foreground = switch (mode) {
      FulfillmentMode.none => scheme.onSurfaceVariant,
      FulfillmentMode.delivery => scheme.onPrimary,
      FulfillmentMode.pickup => scheme.onSecondaryFixed,
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.spacing.sm,
        vertical: context.spacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: context.radius.fullRadius,
      ),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FulfillmentTile extends StatelessWidget {
  const _FulfillmentTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final isOn = enabled && selected;

    return Semantics(
      button: true,
      enabled: enabled,
      checked: isOn,
      inMutuallyExclusiveGroup: true,
      label: '$title. $subtitle',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: isOn ? scheme.primaryFixed : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: context.radius.mdRadius,
          side: BorderSide(
            color: isOn ? scheme.primary : scheme.outlineVariant,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(spacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isOn ? scheme.primary : scheme.surfaceContainer,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    size: 22,
                    color: isOn ? scheme.onPrimary : scheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: spacing.xs + 2),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isOn ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: spacing.xs),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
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
