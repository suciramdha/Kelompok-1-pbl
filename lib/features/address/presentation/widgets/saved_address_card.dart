import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_badge.dart';
import '../../domain/entities/saved_address.dart';

enum _AddressMenuAction { setPrimary, edit, delete }

/// Kartu satu alamat tersimpan: label, penerima, kontak, alamat, dan menu aksi.
class SavedAddressCard extends StatelessWidget {
  const SavedAddressCard({
    super.key,
    required this.address,
    required this.onEdit,
    required this.onDelete,
    required this.onSetPrimary,
  });

  final SavedAddress address;

  /// Tap di mana pun pada kartu membuka form ubah alamat.
  final VoidCallback onEdit;

  final VoidCallback onDelete;
  final VoidCallback onSetPrimary;

  IconData get _icon {
    switch (address.label.trim().toLowerCase()) {
      case 'rumah':
        return Icons.home_rounded;
      case 'kantor':
        return Icons.work_outline_rounded;
      default:
        return Icons.location_on_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Semantics(
      button: true,
      label: 'Ubah alamat ${address.label}',
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: context.radius.lgRadius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onEdit,
          child: Padding(
            padding: EdgeInsets.all(spacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: context.radius.baseRadius,
                    ),
                    child: Icon(_icon, size: 22, color: scheme.primary),
                  ),
                ),
                SizedBox(width: spacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: spacing.sm,
                        runSpacing: spacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            address.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (address.isPrimary)
                            const AppBadge(
                              label: 'Utama',
                              tone: AppBadgeTone.brand,
                            ),
                        ],
                      ),
                      SizedBox(height: spacing.xs),
                      Text(
                        address.recipientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                      SizedBox(height: spacing.xs),
                      Text(
                        address.phone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(height: spacing.sm),
                      Text(
                        address.addressLine,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium,
                      ),
                      if (address.detail.trim().isNotEmpty) ...[
                        SizedBox(height: spacing.xs),
                        Text(
                          'Patokan: ${address.detail}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: spacing.xs),
                PopupMenuButton<_AddressMenuAction>(
                  tooltip: 'Aksi alamat',
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                  onSelected: (action) {
                    switch (action) {
                      case _AddressMenuAction.setPrimary:
                        onSetPrimary();
                      case _AddressMenuAction.edit:
                        onEdit();
                      case _AddressMenuAction.delete:
                        onDelete();
                    }
                  },
                  itemBuilder: (context) => [
                    if (!address.isPrimary)
                      const PopupMenuItem(
                        value: _AddressMenuAction.setPrimary,
                        child: Text('Jadikan utama'),
                      ),
                    const PopupMenuItem(
                      value: _AddressMenuAction.edit,
                      child: Text('Ubah'),
                    ),
                    const PopupMenuItem(
                      value: _AddressMenuAction.delete,
                      child: Text('Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
