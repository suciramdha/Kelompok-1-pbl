import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';

/// Sheet bawah pemilih lokasi: judul, aksi cari, alamat terdeteksi, konfirmasi.
///
/// Sheet berada di luar area peta agar atribusi OSM tetap terlihat dan sheet
/// bisa tumbuh/scroll saat text scale besar.
class AddressPickerSheet extends StatelessWidget {
  const AddressPickerSheet({
    super.key,
    required this.addressLabel,
    required this.address,
    required this.isLoading,
    required this.hasError,
    required this.onSearch,
    required this.onConfirm,
  });

  final String? addressLabel;
  final String? address;
  final bool isLoading;
  final bool hasError;
  final VoidCallback onSearch;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;

    final title = Semantics(
      header: true,
      child: Text(
        'Pilih lokasi',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: textTheme.headlineMedium,
      ),
    );
    final searchButton = AppButton(
      label: 'Cari',
      variant: AppButtonVariant.secondary,
      icon: Icons.search_rounded,
      padding: EdgeInsets.symmetric(
        horizontal: spacing.lg,
        vertical: spacing.sm,
      ),
      onPressed: onSearch,
    );

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius.xl)),
        boxShadow: context.elevation.sheet,
      ),
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.only(bottom: spacing.md),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: screenHeight * 0.55),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.only(top: spacing.sm),
                child: ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.outlineVariant,
                      borderRadius: radius.fullRadius,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    spacing.margin,
                    spacing.md,
                    spacing.margin,
                    spacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (largeText) ...[
                        title,
                        SizedBox(height: spacing.sm),
                        Align(
                          alignment: Alignment.centerRight,
                          child: searchButton,
                        ),
                      ] else
                        Row(
                          children: [
                            Expanded(child: title),
                            SizedBox(width: spacing.sm),
                            searchButton,
                          ],
                        ),
                      SizedBox(height: spacing.lg),
                      _AddressBlock(
                        addressLabel: addressLabel,
                        address: address,
                        isLoading: isLoading,
                        hasError: hasError,
                      ),
                      SizedBox(height: spacing.lg),
                      AppButton(
                        label: 'Konfirmasi',
                        expand: true,
                        labelMaxLines: 2,
                        onPressed: onConfirm,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddressBlock extends StatelessWidget {
  const _AddressBlock({
    required this.addressLabel,
    required this.address,
    required this.isLoading,
    required this.hasError,
  });

  final String? addressLabel;
  final String? address;
  final bool isLoading;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    final label = addressLabel?.trim() ?? '';
    final line = address?.trim() ?? '';
    final showError = hasError || (!isLoading && label.isEmpty && line.isEmpty);

    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: context.radius.mdRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.location_on_outlined,
              size: 20,
              color: scheme.primary,
            ),
          ),
          SizedBox(width: spacing.sm),
          Expanded(
            child: isLoading
                ? Semantics(
                    liveRegion: true,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.primary,
                          ),
                        ),
                        SizedBox(width: spacing.sm),
                        Flexible(
                          child: Text(
                            'Mencari alamat...',
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : showError
                ? Text(
                    'Alamat tidak terdeteksi. Geser peta atau cari alamat lain.',
                    style: textTheme.bodySmall?.copyWith(color: scheme.error),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (label.isNotEmpty) ...[
                        Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: spacing.xs),
                      ],
                      if (line.isNotEmpty)
                        Text(
                          line,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
