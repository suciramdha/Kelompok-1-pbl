import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../models/order_record.dart';

/// Alamat tujuan delivery apa adanya saat checkout.
class OrderDetailAddressCard extends StatelessWidget {
  const OrderDetailAddressCard({super.key, required this.address});

  final OrderDeliveryAddress address;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final phone = address.phone?.trim() ?? '';
    final detail = address.detail?.trim() ?? '';
    final note = address.note?.trim() ?? '';

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: context.radius.lgRadius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: context.elevation.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.location_on_rounded,
              size: 22,
              color: scheme.primary,
            ),
          ),
          SizedBox(width: spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Diantar ke',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                SizedBox(height: spacing.xs),
                Text(
                  address.recipientName,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (phone.isNotEmpty) ...[
                  SizedBox(height: spacing.xs),
                  Text(
                    phone,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                SizedBox(height: spacing.xs),
                Text(address.addressLine, style: textTheme.bodyMedium),
                if (detail.isNotEmpty) ...[
                  SizedBox(height: spacing.xs),
                  Text(
                    'Patokan: $detail',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (note.isNotEmpty) ...[
                  SizedBox(height: spacing.xs),
                  Text(
                    'Catatan alamat: $note',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
