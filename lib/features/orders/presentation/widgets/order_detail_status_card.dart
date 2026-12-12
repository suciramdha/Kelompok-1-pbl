import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_badge.dart';
import '../../../../shared/widgets/app_order_status_timeline.dart';
import '../models/order_record.dart';

/// Kartu status hero + timeline untuk halaman Detail Pesanan.
class OrderDetailStatusCard extends StatelessWidget {
  const OrderDetailStatusCard({super.key, required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stacked = width < 340 || textScale > 1.2;
    final cancelled = order.status == OrderStatus.cancelled;
    final tone = _statusTone(order.status, scheme);
    final updatedLabel = order.statusUpdatedLabel;

    final statusBlock = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tone.background,
              shape: BoxShape.circle,
            ),
            child: Icon(tone.icon, size: 18, color: tone.foreground),
          ),
        ),
        SizedBox(width: spacing.sm),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              order.status.label.toUpperCase(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: _statusLabelColor(order.status, scheme),
              ),
            ),
          ),
        ),
      ],
    );

    final fulfillmentBadge = AppBadge(
      label: order.fulfillment.label,
      icon: order.fulfillment == OrderFulfillment.delivery
          ? Icons.delivery_dining_outlined
          : Icons.storefront_outlined,
    );

    final updatedText = updatedLabel == null
        ? null
        : Text(
            'Diperbarui $updatedLabel',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          );

    final meta = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              statusBlock,
              SizedBox(height: spacing.sm),
              Wrap(
                spacing: spacing.sm,
                runSpacing: spacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [fulfillmentBadge, ?updatedText],
              ),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: statusBlock),
              SizedBox(width: spacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  fulfillmentBadge,
                  if (updatedText != null) ...[
                    const SizedBox(height: 2),
                    updatedText,
                  ],
                ],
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
          meta,
          SizedBox(height: spacing.md),
          Text(
            _description(order),
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (cancelled && order.cancelReason != null) ...[
            SizedBox(height: spacing.md),
            _CancellationReason(reason: order.cancelReason!),
          ] else if (!cancelled) ...[
            SizedBox(height: spacing.lg),
            AppOrderStatusTimeline(steps: _buildSteps(order)),
          ],
        ],
      ),
    );
  }
}

class _CancellationReason extends StatelessWidget {
  const _CancellationReason({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Container(
      padding: EdgeInsets.all(spacing.sm),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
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
              'Alasan: $reason',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

typedef _StepDefinition = ({String label, IconData icon});

const _pickupSteps = <_StepDefinition>[
  (label: 'Dikonfirmasi', icon: Icons.check_rounded),
  (label: 'Dimasak', icon: Icons.soup_kitchen_outlined),
  (label: 'Siap Diambil', icon: Icons.storefront_outlined),
  (label: 'Selesai', icon: Icons.task_alt_rounded),
];

const _deliverySteps = <_StepDefinition>[
  (label: 'Dikonfirmasi', icon: Icons.check_rounded),
  (label: 'Dimasak', icon: Icons.soup_kitchen_outlined),
  (label: 'Diantar', icon: Icons.delivery_dining_outlined),
  (label: 'Selesai', icon: Icons.task_alt_rounded),
];

({IconData icon, Color background, Color foreground}) _statusTone(
  OrderStatus status,
  ColorScheme scheme,
) {
  return switch (status) {
    OrderStatus.confirmed => (
      icon: Icons.check_circle_outline_rounded,
      background: scheme.secondaryFixed,
      foreground: scheme.onSecondaryFixedVariant,
    ),
    OrderStatus.cooking => (
      icon: Icons.soup_kitchen_outlined,
      background: scheme.secondaryFixed,
      foreground: scheme.onSecondaryFixedVariant,
    ),
    OrderStatus.ready => (
      icon: Icons.storefront_outlined,
      background: scheme.secondaryFixed,
      foreground: scheme.onSecondaryFixedVariant,
    ),
    OrderStatus.delivering => (
      icon: Icons.delivery_dining_outlined,
      background: scheme.secondaryFixed,
      foreground: scheme.onSecondaryFixedVariant,
    ),
    OrderStatus.completed => (
      icon: Icons.task_alt_rounded,
      background: scheme.surfaceContainer,
      foreground: scheme.tertiary,
    ),
    OrderStatus.cancelled => (
      icon: Icons.cancel_outlined,
      background: scheme.errorContainer,
      foreground: scheme.onErrorContainer,
    ),
  };
}

Color _statusLabelColor(OrderStatus status, ColorScheme scheme) {
  return switch (status) {
    OrderStatus.confirmed ||
    OrderStatus.cooking ||
    OrderStatus.ready ||
    OrderStatus.delivering => scheme.secondary,
    OrderStatus.completed => scheme.tertiary,
    OrderStatus.cancelled => scheme.error,
  };
}

String _description(OrderRecord order) {
  return switch (order.status) {
    OrderStatus.confirmed =>
      'Pesanan dikonfirmasi warung & masuk antrean dapur.',
    OrderStatus.cooking =>
      'Warung sedang memasak pesananmu. Mohon tunggu sebentar.',
    OrderStatus.ready => 'Pesananmu sudah siap, silakan ambil di outlet.',
    OrderStatus.delivering => 'Pesanan sedang diantar kurir ke alamatmu.',
    OrderStatus.completed =>
      order.fulfillment == OrderFulfillment.pickup
          ? 'Pesanan sudah selesai diambil. Terima kasih!'
          : 'Pesanan sudah selesai diantar. Terima kasih!',
    OrderStatus.cancelled => 'Pesanan dibatalkan.',
  };
}

int _activeIndex(OrderRecord order) {
  return switch (order.status) {
    OrderStatus.confirmed => 0,
    OrderStatus.cooking => 1,
    // Pickup: ready (2); delivery: delivering (2). Keduanya menempati
    // langkah ketiga pada definisi langkah sesuai fulfillment di bawah.
    OrderStatus.ready || OrderStatus.delivering => 2,
    OrderStatus.completed => 3,
    OrderStatus.cancelled => 0,
  };
}

List<AppOrderTimelineStep> _buildSteps(OrderRecord order) {
  final definitions = order.fulfillment == OrderFulfillment.pickup
      ? _pickupSteps
      : _deliverySteps;
  final activeIndex = _activeIndex(order);
  final showTime = order.status.isActive && order.statusUpdatedLabel != null;

  return [
    for (var index = 0; index < definitions.length; index++)
      AppOrderTimelineStep(
        label: definitions[index].label,
        icon: definitions[index].icon,
        state: order.status == OrderStatus.completed
            ? AppOrderTimelineStepState.done
            : index < activeIndex
            ? AppOrderTimelineStepState.done
            : index == activeIndex
            ? AppOrderTimelineStepState.active
            : AppOrderTimelineStepState.upcoming,
        timeLabel: showTime && index == activeIndex
            ? order.statusUpdatedLabel
            : null,
      ),
  ];
}
