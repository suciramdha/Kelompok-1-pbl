import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/utils/rupiah.dart';
import '../providers/cart_provider.dart';
import 'cart_section_card.dart';

/// Section rincian pembayaran dari quote server.
///
/// Tanpa quote sah tidak ada total akhir yang ditampilkan: keadaannya
/// memuat, gagal dengan jalan coba lagi, atau menunggu alamat.
class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.cart, this.onRetryQuote});

  final CartState cart;
  final VoidCallback? onRetryQuote;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
    final quote = cart.quote;
    final error = cart.quoteError;

    return CartSectionCard(
      icon: Icons.receipt_long_rounded,
      title: 'Rincian Pembayaran',
      gap: spacing.sm,
      children: [
        _SummaryRow(
          label: 'Subtotal Pesanan (${cart.itemCount} Item)',
          amount: cart.subtotal,
        ),
        if (cart.quoteLoading)
          const _QuoteLoading()
        else if (error != null)
          _QuoteError(message: error, onRetry: onRetryQuote)
        else if (quote == null)
          Text(
            'Pilih alamat pengantaran supaya ongkir dan total bisa '
            'dihitung.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          )
        else ...[
          if (cart.isDelivery) ...[
            _SummaryRow(
              label: 'Ongkos Kirim',
              amount: quote.deliveryFee,
              amountLabel: quote.deliveryFee == 0 ? 'Gratis' : null,
            ),
            if (quote.distanceKm != null)
              Text(
                'Jarak pengantaran sekitar '
                '${quote.distanceKm!.toStringAsFixed(1).replaceAll('.', ',')} km',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
          ],
          _SummaryRow(
            label: 'Biaya Layanan & Kemasan',
            amount: quote.serviceFee,
            labelTrailing: Icon(
              Icons.eco_rounded,
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
          ),
          Divider(
            height: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
          _TotalRow(total: quote.total),
        ],
      ],
    );
  }
}

class _QuoteLoading extends StatelessWidget {
  const _QuoteLoading();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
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
          SizedBox(width: context.spacing.sm),
          Expanded(
            child: Text(
              'Menghitung rincian pembayaran...',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuoteError extends StatelessWidget {
  const _QuoteError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Container(
            padding: EdgeInsets.all(spacing.md),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: context.radius.baseRadius,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.error_outline_rounded,
                    color: scheme.onErrorContainer,
                  ),
                ),
                SizedBox(width: spacing.sm),
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onErrorContainer),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onRetry != null) ...[
          SizedBox(height: spacing.sm),
          AppButton(
            label: 'Coba Lagi',
            variant: AppButtonVariant.secondary,
            expand: true,
            onPressed: onRetry,
          ),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.amount,
    this.amountLabel,
    this.labelTrailing,
  });

  final String label;
  final int amount;

  /// Pengganti nominal, mis. `Gratis` untuk ongkir nol dari server.
  final String? amountLabel;
  final Widget? labelTrailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final stacked = _isStacked(context);

    final labelText = Text(
      label,
      style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
    );
    final trailing = labelTrailing;
    final labelWidget = trailing == null
        ? labelText
        : Wrap(
            spacing: spacing.xs,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [labelText, trailing],
          );
    final amountText = Text(
      amountLabel ?? formatRupiah(amount),
      maxLines: 1,
      style: textTheme.bodyMedium?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          labelWidget,
          SizedBox(height: spacing.xs),
          Align(alignment: Alignment.centerRight, child: amountText),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: labelWidget),
        SizedBox(width: spacing.sm),
        amountText,
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final stacked = _isStacked(context);

    final label = Text(
      'Total Akhir',
      style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    );
    final amount = Text(
      formatRupiah(total),
      maxLines: 1,
      style: textTheme.headlineLarge?.copyWith(
        color: scheme.primary,
        fontWeight: FontWeight.w800,
      ),
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          SizedBox(height: spacing.xs),
          Align(alignment: Alignment.centerRight, child: amount),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: label),
        SizedBox(width: spacing.sm),
        amount,
      ],
    );
  }
}

bool _isStacked(BuildContext context) {
  final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
  return largeText || MediaQuery.sizeOf(context).width < 340;
}
