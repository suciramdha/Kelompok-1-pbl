import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../cart/presentation/widgets/cart_section_card.dart';

/// Kartu kode QRIS yang siap dipindai.
///
/// QR dirender hitam-putih tanpa tint, di atas bidang putih dengan quiet zone
/// yang cukup. Ukurannya mengecil saat text scale besar dan dibatasi lebar
/// kartu agar tidak overflow di 320 dp.
class QrisCard extends StatelessWidget {
  const QrisCard({
    super.key,
    required this.merchantName,
    required this.brandName,
    required this.amountLabel,
    required this.imageBytes,
  });

  /// Nama merchant terdaftar pada payload QRIS, mis. `Lokuak Lesehan`.
  final String merchantName;

  /// Nama brand yang ditampilkan di bawah merchant.
  final String brandName;

  final String amountLabel;
  final Uint8List imageBytes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return CartCardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: context.radius.mdRadius,
                ),
                child: Icon(
                  Icons.qr_code_2_rounded,
                  size: 26,
                  color: scheme.primary,
                ),
              ),
              SizedBox(width: spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      merchantName,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'QRIS • $brandName',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final quietZone = textScale > 1.5 ? spacing.md : spacing.lg;
              final available = math.max(
                constraints.maxWidth - quietZone * 2,
                0.0,
              );
              final qrSize = math.min(_preferredQrSize(textScale), available);

              return Center(
                child: Semantics(
                  image: true,
                  label:
                      'Kode QRIS pembayaran $amountLabel untuk $merchantName',
                  child: Container(
                    padding: EdgeInsets.all(quietZone),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLowest,
                      borderRadius: context.radius.mdRadius,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Image.memory(
                      imageBytes,
                      width: qrSize,
                      height: qrSize,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.none,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stackTrace) {
                        return SizedBox(
                          width: qrSize,
                          height: qrSize,
                          child: Center(
                            child: Text(
                              'Kode QR gagal ditampilkan.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.error,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
          SizedBox(height: spacing.md),
          Text(
            amountLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          SizedBox(height: spacing.xs),
          Text(
            'Pindai dengan aplikasi bank atau e-wallet apa pun yang mendukung '
            'QRIS.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ukuran sisi QR (dp); menyusut saat text scale besar agar copy tetap muat.
double _preferredQrSize(double textScale) {
  if (textScale > 1.5) return 200;
  if (textScale > 1.2) return 224;
  return 248;
}
