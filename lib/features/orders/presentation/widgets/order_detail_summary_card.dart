import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/constants/remote_images.dart';
import '../../../../core/ui/app_badge.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../../shared/widgets/order_item_row.dart';
import '../models/order_record.dart';

/// Rincian item dan ringkasan biaya pesanan pada halaman Detail Pesanan.
class OrderDetailSummaryCard extends StatelessWidget {
  const OrderDetailSummaryCard({super.key, required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackedHeader = width < 340 || textScale > 1.2;
    final cancelled = order.status == OrderStatus.cancelled;

    final headerText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rincian Belanja (${order.items.length} Menu)',
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          '#${order.id}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );

    final headerMeta = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _PaymentBadge(order: order),
        const SizedBox(height: 2),
        Text(
          order.dateLabel,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: context.radius.lgRadius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: context.elevation.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stackedHeader)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                headerText,
                SizedBox(height: spacing.xs),
                _PaymentBadge(order: order),
                const SizedBox(height: 2),
                Text(
                  order.dateLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: headerText),
                SizedBox(width: spacing.sm),
                headerMeta,
              ],
            ),
          SizedBox(height: spacing.md),
          Divider(
            height: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
          SizedBox(height: spacing.md),
          for (var index = 0; index < order.items.length; index++) ...[
            if (index > 0) SizedBox(height: spacing.sm),
            OrderItemRow(
              name: order.items[index].name,
              quantity: order.items[index].quantity,
              imageUrl: RemoteImages.dish(
                order.items[index].imageSeed,
                width: 200,
                height: 200,
              ),
              optionLines: [
                for (final line in order.items[index].optionLines)
                  (label: line.label, value: line.valueText),
              ],
              note: order.items[index].note,
              lineTotal: order.items[index].lineTotal,
              spiceLevel: order.items[index].spiceLevel,
              dimmedPrice: cancelled,
            ),
          ],
          SizedBox(height: spacing.lg),
          _BillBlock(order: order),
        ],
      ),
    );
  }
}

class _PaymentBadge extends StatelessWidget {
  const _PaymentBadge({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final paid = order.isPaid && order.status != OrderStatus.cancelled;

    return AppBadge(
      label: order.paymentLabel,
      tone: paid ? AppBadgeTone.secondary : AppBadgeTone.neutral,
      icon: paid ? Icons.check_circle_outline_rounded : null,
    );
  }
}

class _BillBlock extends StatelessWidget {
  const _BillBlock({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: context.radius.mdRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BillRow(
            label: 'Subtotal Menu (${order.items.length} item)',
            amount: order.subtotal,
          ),
          if (order.fulfillment == OrderFulfillment.delivery) ...[
            SizedBox(height: spacing.sm),
            _BillRow(
              label: 'Ongkos Kirim',
              amount: order.deliveryFee,
              amountLabel: order.deliveryFee == 0 ? 'Gratis' : null,
            ),
          ],
          if (order.serviceFee > 0) ...[
            SizedBox(height: spacing.sm),
            _BillRow(
              label: 'Biaya Layanan & Kemasan',
              amount: order.serviceFee,
            ),
          ],
          if (order.note != null) ...[
            SizedBox(height: spacing.xs),
            Text(
              order.note!,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          SizedBox(height: spacing.sm),
          Divider(
            height: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
          SizedBox(height: spacing.sm),
          _TotalRow(
            total: order.total,
            dimmed: order.status == OrderStatus.cancelled,
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({required this.label, required this.amount, this.amountLabel});

  final String label;
  final int amount;
  final String? amountLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        SizedBox(width: spacing.sm),
        Text(
          amountLabel ?? formatRupiah(amount),
          maxLines: 1,
          style: textTheme.bodySmall?.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.total, required this.dimmed});

  final int total;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final stacked =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.5;

    final label = Text(
      'Total Pembayaran',
      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
    final amount = Text(
      formatRupiah(total),
      maxLines: 1,
      style: textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        color: dimmed ? scheme.onSurfaceVariant : scheme.primary,
      ),
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label,
          SizedBox(height: spacing.xs),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FittedBox(
              alignment: AlignmentDirectional.centerEnd,
              fit: BoxFit.scaleDown,
              child: amount,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: label),
        SizedBox(width: spacing.sm),
        FittedBox(
          alignment: AlignmentDirectional.centerEnd,
          fit: BoxFit.scaleDown,
          child: amount,
        ),
      ],
    );
  }
}
