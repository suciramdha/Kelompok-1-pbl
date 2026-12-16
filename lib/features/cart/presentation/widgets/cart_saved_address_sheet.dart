import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_badge.dart';
import '../../../../core/ui/app_button.dart';
import '../../../address/domain/entities/saved_address.dart';

/// Hasil sheet alamat keranjang: memilih alamat, menambah, atau mengelola.
class CartAddressChoice {
  const CartAddressChoice.select(this.addressId)
    : isAdd = false,
      isManage = false;
  const CartAddressChoice.add()
    : addressId = null,
      isAdd = true,
      isManage = false;
  const CartAddressChoice.manage()
    : addressId = null,
      isAdd = false,
      isManage = true;

  final String? addressId;
  final bool isAdd;
  final bool isManage;
}

/// Sheet pemilih alamat pengantaran dari alamat yang sudah tersimpan.
class CartSavedAddressSheet extends StatelessWidget {
  const CartSavedAddressSheet({
    super.key,
    required this.addresses,
    required this.selectedId,
  });

  final List<SavedAddress> addresses;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: spacing.md),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.only(top: spacing.sm, bottom: spacing.sm),
              child: Center(
                child: ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.outlineVariant,
                      borderRadius: context.radius.fullRadius,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.lg,
                0,
                spacing.sm,
                spacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Pilih Alamat Pengantaran',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.fromLTRB(
                  spacing.margin,
                  spacing.xs,
                  spacing.margin,
                  spacing.md,
                ),
                children: [
                  for (final address in addresses) ...[
                    _AddressOption(
                      address: address,
                      selected: address.id == selectedId,
                      onTap: () =>
                          Navigator.of(context)
                              .pop(CartAddressChoice.select(address.id)),
                    ),
                    SizedBox(height: spacing.sm),
                  ],
                  AppButton(
                    label: 'Tambah Alamat',
                    variant: AppButtonVariant.secondary,
                    icon: Icons.add_location_alt_outlined,
                    expand: true,
                    onPressed: () =>
                        Navigator.of(context)
                            .pop(const CartAddressChoice.add()),
                  ),
                  SizedBox(height: spacing.sm),
                  AppButton(
                    label: 'Kelola Alamat',
                    variant: AppButtonVariant.ghost,
                    expand: true,
                    onPressed: () =>
                        Navigator.of(context)
                            .pop(const CartAddressChoice.manage()),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressOption extends StatelessWidget {
  const _AddressOption({
    required this.address,
    required this.selected,
    required this.onTap,
  });

  final SavedAddress address;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Semantics(
      button: true,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      label: 'Kirim ke ${address.label}. ${address.addressLine}',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: context.radius.lgRadius,
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(spacing.lg),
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
                      Wrap(
                        spacing: spacing.sm,
                        runSpacing: spacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            address.label,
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
                        style: textTheme.bodyMedium,
                      ),
                      SizedBox(height: spacing.xs),
                      Text(
                        address.addressLine,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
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
                if (selected) ...[
                  SizedBox(width: spacing.sm),
                  ExcludeSemantics(
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: scheme.primary,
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
