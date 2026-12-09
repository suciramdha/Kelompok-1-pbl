import 'package:flutter/material.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../domain/entities/saved_address.dart';
import 'address_map_pin.dart';

/// Kartu lokasi pengantaran di form alamat.
///
/// Menampilkan ajakan memilih lokasi atau preview statis (bukan peta jaringan)
/// setelah lokasi dipilih, plus tombol untuk membuka pemilih lokasi.
class AddressLocationCard extends StatelessWidget {
  const AddressLocationCard({
    super.key,
    required this.location,
    required this.onPick,
    this.errorText,
  });

  final AddressPicked? location;
  final VoidCallback onPick;
  final String? errorText;

  String get _addressText {
    final picked = location;
    if (picked == null) return '';

    final address = picked.address?.trim() ?? '';
    if (address.isNotEmpty) return address;

    return '${picked.latitude.toStringAsFixed(5)}, '
        '${picked.longitude.toStringAsFixed(5)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final hasLocation = location != null;

    return Semantics(
      button: true,
      container: true,
      label: hasLocation ? 'Ubah lokasi pengantaran' : 'Pilih lokasi di peta',
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: context.radius.lgRadius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPick,
          child: Padding(
            padding: EdgeInsets.all(spacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasLocation) ...[
                  _LocationPreview(
                    address: _addressText,
                    style: textTheme,
                    scheme: scheme,
                    spacing: spacing,
                    radius: context.radius,
                  ),
                  SizedBox(height: spacing.md),
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainer,
                            borderRadius: context.radius.mdRadius,
                          ),
                          child: Icon(
                            Icons.map_outlined,
                            size: 22,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      SizedBox(width: spacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lokasi belum dipilih',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: spacing.xs),
                            Text(
                              'Pilih lokasi di peta supaya alamat lebih akurat.',
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                if (errorText != null) ...[
                  SizedBox(height: spacing.sm),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      errorText!,
                      style: textTheme.bodySmall?.copyWith(color: scheme.error),
                    ),
                  ),
                ],
                SizedBox(height: spacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ExcludeSemantics(
                    child: AppButton(
                      label: hasLocation ? 'Ubah Lokasi' : 'Pilih di Peta',
                      variant: AppButtonVariant.secondary,
                      icon: hasLocation
                          ? Icons.edit_location_alt_outlined
                          : Icons.map_outlined,
                      expand: true,
                      labelMaxLines: 2,
                      onPressed: onPick,
                    ),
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

class _LocationPreview extends StatelessWidget {
  const _LocationPreview({
    required this.address,
    required this.style,
    required this.scheme,
    required this.spacing,
    required this.radius,
  });

  final String address;
  final TextTheme style;
  final ColorScheme scheme;
  final AppSpacing spacing;
  final AppRadius radius;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: radius.mdRadius,
          child: Container(
            height: 140,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: radius.mdRadius,
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      painter: _MapPreviewPainter(
                        gridColor: scheme.outlineVariant.withValues(alpha: 0.5),
                        roadColor: scheme.surfaceContainerHighest,
                        step: spacing.xl,
                      ),
                    ),
                  ),
                ),
                const Center(child: ExcludeSemantics(child: AddressMapPin())),
              ],
            ),
          ),
        ),
        SizedBox(height: spacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.location_on_outlined,
                size: 18,
                color: scheme.primary,
              ),
            ),
            SizedBox(width: spacing.sm),
            Expanded(
              child: Text(
                address,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: style.bodyMedium,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Grid dan jalan sederhana sebagai pengganti peta jaringan di dalam form.
class _MapPreviewPainter extends CustomPainter {
  const _MapPreviewPainter({
    required this.gridColor,
    required this.roadColor,
    required this.step,
  });

  final Color gridColor;
  final Color roadColor;
  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final roadPaint = Paint()
      ..color = roadColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    final mainRoad = Path()
      ..moveTo(0, size.height * 0.72)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.58,
        size.width * 0.6,
        size.height * 0.78,
        size.width,
        size.height * 0.5,
      );
    canvas.drawPath(mainRoad, roadPaint);

    final crossRoad = Path()
      ..moveTo(size.width * 0.3, 0)
      ..lineTo(size.width * 0.46, size.height);
    canvas.drawPath(crossRoad, roadPaint);
  }

  @override
  bool shouldRepaint(_MapPreviewPainter oldDelegate) {
    return oldDelegate.gridColor != gridColor ||
        oldDelegate.roadColor != roadColor ||
        oldDelegate.step != step;
  }
}
