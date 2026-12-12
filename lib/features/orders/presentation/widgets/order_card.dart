import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/constants/remote_images.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../../shared/widgets/order_item_row.dart';
import '../models/order_record.dart';
import 'order_status_badge.dart';

/// Satu kartu = satu pesanan/checkout, berisi 1..n item.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.onDetail,
    required this.onCancel,
    required this.onReorder,
    required this.onContact,
    this.expandItems = false,
  });

  final OrderRecord order;
  final VoidCallback onDetail;
  final VoidCallback onCancel;
  final VoidCallback onReorder;
  final VoidCallback onContact;

  /// Saat pencarian aktif, tampilkan semua item agar hasil tidak tersembunyi.
  final bool expandItems;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final largeText = textScale > 1.5;
    final stackMeta = textScale > 1.2;
    final stackActions = width < 380 || largeText;
    final stackTotal = width < 360 || largeText;

    final visibleItems = expandItems ? order.items : order.visibleItems;
    final detailButton = AppButton(
      label: 'Detail Pesanan',
      icon: Icons.receipt_long_outlined,
      onPressed: onDetail,
      expand: true,
      labelMaxLines: 2,
    );

    final Widget? secondaryAction = switch (order.status) {
      OrderStatus.confirmed => AppButton(
        label: 'Batalkan',
        icon: Icons.cancel_outlined,
        variant: AppButtonVariant.dangerTonal,
        onPressed: onCancel,
        expand: true,
        labelMaxLines: 2,
      ),
      OrderStatus.cooking ||
      OrderStatus.ready ||
      OrderStatus.delivering => AppButton(
        label: 'Hubungi Warung',
        icon: Icons.chat_bubble_outline_rounded,
        variant: AppButtonVariant.neutral,
        onPressed: onContact,
        expand: true,
        labelMaxLines: 2,
      ),
      OrderStatus.completed => AppButton(
        label: 'Pesan Lagi',
        icon: Icons.restart_alt_rounded,
        variant: AppButtonVariant.secondary,
        onPressed: onReorder,
        expand: true,
        labelMaxLines: 2,
      ),
      OrderStatus.cancelled => null,
    };

    final metaLeft = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '#${order.id}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          order.dateLabel,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );

    final statusBadge = OrderStatusBadge(status: order.status);
    final methodLine = order.isActive
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                order.fulfillment == OrderFulfillment.delivery
                    ? Icons.delivery_dining_outlined
                    : Icons.storefront_outlined,
                size: 14,
                color: scheme.secondary,
              ),
              const SizedBox(width: 4),
              Text(
                order.fulfillment.label,
                maxLines: 1,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          )
        : null;

    final rightMeta = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        statusBadge,
        if (methodLine != null) ...[const SizedBox(height: 2), methodLine],
      ],
    );

    final meta = stackMeta
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              metaLeft,
              SizedBox(height: spacing.xs),
              Align(alignment: Alignment.centerRight, child: rightMeta),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: metaLeft),
              SizedBox(width: spacing.sm),
              rightMeta,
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
          meta,
          SizedBox(height: spacing.md),
          for (var index = 0; index < visibleItems.length; index++) ...[
            OrderItemRow(
              name: visibleItems[index].name,
              quantity: visibleItems[index].quantity,
              imageUrl: RemoteImages.dish(
                visibleItems[index].imageSeed,
                width: 200,
                height: 200,
              ),
              optionLines: [
                for (final line in visibleItems[index].optionLines)
                  (label: line.label, value: line.valueText),
              ],
              note: visibleItems[index].note,
              lineTotal: visibleItems[index].lineTotal,
              spiceLevel: visibleItems[index].spiceLevel,
            ),
            if (index != visibleItems.length - 1) SizedBox(height: spacing.sm),
          ],
          if (!expandItems && order.hiddenItemCount > 0)
            Padding(
              padding: EdgeInsets.only(top: spacing.xs),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onDetail,
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.secondary,
                    alignment: Alignment.centerLeft,
                    minimumSize: const Size(0, kMinInteractiveDimension),
                    padding: EdgeInsets.symmetric(horizontal: spacing.sm),
                  ),
                  icon: const Icon(Icons.expand_more_rounded, size: 18),
                  label: Text('+${order.hiddenItemCount} menu lainnya'),
                ),
              ),
            ),
          if (order.status == OrderStatus.cancelled &&
              order.cancelReason != null) ...[
            SizedBox(height: spacing.sm),
            Container(
              padding: EdgeInsets.all(spacing.sm),
              decoration: BoxDecoration(
                color: scheme.errorContainer.withValues(alpha: 0.5),
                borderRadius: context.radius.mdRadius,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: scheme.onErrorContainer,
                  ),
                  SizedBox(width: spacing.xs),
                  Expanded(
                    child: Text(
                      order.cancelReason!,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: spacing.sm),
          Container(
            padding: EdgeInsets.only(top: spacing.sm),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
            child: stackTotal
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TotalLabels(order: order),
                      SizedBox(height: spacing.xs),
                      _TotalAmount(order: order),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: _TotalLabels(order: order)),
                      SizedBox(width: spacing.sm),
                      _TotalAmount(order: order),
                    ],
                  ),
          ),
          SizedBox(height: spacing.md),
          if (secondaryAction == null)
            Align(
              alignment: Alignment.centerRight,
              child: AppButton(
                label: 'Detail Pesanan',
                icon: Icons.receipt_long_outlined,
                onPressed: onDetail,
                labelMaxLines: 2,
              ),
            )
          else if (stackActions)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                secondaryAction,
                SizedBox(height: spacing.sm),
                detailButton,
              ],
            )
          else
            Row(
              children: [
                Expanded(child: secondaryAction),
                SizedBox(width: spacing.sm),
                Expanded(child: detailButton),
              ],
            ),
        ],
      ),
    );
  }
}

class _TotalLabels extends StatelessWidget {
  const _TotalLabels({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total Pesanan',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        Text(
          order.paymentLabel,
          maxLines: 2,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (order.note != null)
          Text(
            order.note!,
            maxLines: 2,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _TotalAmount extends StatelessWidget {
  const _TotalAmount({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Text(
      formatRupiah(order.total),
      maxLines: 1,
      style: AppTypography.price.copyWith(
        color: order.status == OrderStatus.cancelled
            ? scheme.onSurfaceVariant
            : scheme.primary,
      ),
    );
  }
}
