import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../../shared/widgets/app_order_status_timeline.dart';
import '../../../orders/domain/entities/placed_order.dart';
import 'kasir_failure_message.dart';
import 'kasir_order_card.dart';

/// Bottom sheet detail read-only satu pesanan, dengan aksi status bila relevan.
class KasirOrderDetailSheet extends StatefulWidget {
  const KasirOrderDetailSheet({
    super.key,
    required this.order,
    required this.onUpdateStatus,
  });

  final PlacedOrder order;
  final Future<void> Function(String status) onUpdateStatus;

  @override
  State<KasirOrderDetailSheet> createState() => _KasirOrderDetailSheetState();
}

class _KasirOrderDetailSheetState extends State<KasirOrderDetailSheet> {
  bool _isUpdating = false;
  String? _errorMessage;

  ({String label, String status})? get _nextStatusAction {
    final order = widget.order;
    return switch (order.status) {
      'confirmed' => (label: 'Tandai Dimasak', status: 'cooking'),
      'cooking' when order.fulfillment == 'delivery' => (
        label: 'Tandai Diantar',
        status: 'delivering',
      ),
      'cooking' => (label: 'Tandai Siap Ambil', status: 'ready'),
      'ready' => (label: 'Tandai Selesai', status: 'completed'),
      'delivering' => (label: 'Tandai Selesai', status: 'completed'),
      _ => null,
    };
  }

  Future<void> _updateStatus(String status) async {
    if (_isUpdating) return;
    setState(() {
      _isUpdating = true;
      _errorMessage = null;
    });
    try {
      await widget.onUpdateStatus(status);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isUpdating = false;
        _errorMessage = kasirFailureMessage(error);
      });
    }
  }

  List<AppOrderTimelineStep> _steps(PlacedOrder order) {
    final isDelivery = order.fulfillment == 'delivery';
    final activeIndex = switch (order.status) {
      'confirmed' => 0,
      'cooking' => 1,
      'ready' => 2,
      'delivering' => 2,
      'completed' => 3,
      _ => -1,
    };
    final labels = <({String label, IconData icon})>[
      (label: 'Dikonfirmasi', icon: Icons.receipt_long_outlined),
      (label: 'Dimasak', icon: Icons.soup_kitchen_rounded),
      (
        label: isDelivery ? 'Diantar' : 'Siap Ambil',
        icon: isDelivery
            ? Icons.delivery_dining_outlined
            : Icons.storefront_rounded,
      ),
      (label: 'Selesai', icon: Icons.check_circle_outline_rounded),
    ];
    return [
      for (var i = 0; i < labels.length; i++)
        AppOrderTimelineStep(
          label: labels[i].label,
          icon: labels[i].icon,
          state: order.status == 'completed' || i < activeIndex
              ? AppOrderTimelineStepState.done
              : i == activeIndex
              ? AppOrderTimelineStepState.active
              : AppOrderTimelineStepState.upcoming,
        ),
    ];
  }

  String _paymentMethodLabel(String method) => switch (method) {
    'qris' => 'QRIS',
    'cash' => 'Tunai',
    _ => method,
  };

  String _paymentStatusLabel(String status) => switch (status) {
    'unpaid' => 'Belum Bayar',
    'waiting_confirmation' => 'Menunggu Konfirmasi',
    'paid' => 'Lunas',
    'refunded' => 'Dikembalikan',
    _ => status,
  };

  String _fulfillmentLabel(String value) => switch (value) {
    'delivery' => 'Diantar ke Alamat',
    'pickup' => 'Ambil Sendiri di Outlet',
    _ => value,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final order = widget.order;
    final nextAction = _nextStatusAction;
    final address = order.address;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(radius.xl),
              topRight: Radius.circular(radius.xl),
            ),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              spacing.lg,
              spacing.sm,
              spacing.lg,
              spacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: spacing.xl + spacing.lg,
                    height: spacing.xs,
                    decoration: BoxDecoration(
                      color: scheme.outlineVariant,
                      borderRadius: radius.fullRadius,
                    ),
                  ),
                ),
                SizedBox(height: spacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Detail Pesanan',
                              style: textTheme.titleLarge,
                            ),
                          ),
                          SizedBox(height: spacing.xs),
                          Text(
                            '${order.orderNumber.isNotEmpty ? '#${order.orderNumber}' : order.id} · '
                            '${kasirOrderStatusLabel(order)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(height: spacing.xs),
                          Text(
                            kasirRelativeTimeLabel(order.createdAt),
                            maxLines: 1,
                            softWrap: false,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: spacing.sm),
                    KasirOrderStatusPill(order: order),
                  ],
                ),
                if (order.status != 'cancelled') ...[
                  SizedBox(height: spacing.lg),
                  AppOrderStatusTimeline(steps: _steps(order)),
                ],
                SizedBox(height: spacing.lg),
                Text('Item Pesanan', style: textTheme.titleMedium),
                SizedBox(height: spacing.sm),
                if (order.items.isEmpty)
                  Text(
                    'Tidak ada item pada pesanan ini.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (var i = 0; i < order.items.length; i++) ...[
                    Container(
                      padding: EdgeInsets.all(spacing.md),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLow,
                        borderRadius: radius.mdRadius,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${order.items[i].quantity}x ${order.items[i].nameSnapshot}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                for (final option in order.items[i].options)
                                  Padding(
                                    padding: EdgeInsets.only(top: spacing.xs),
                                    child: Text(
                                      '${option.groupLabelSnapshot}: '
                                      '${option.optionLabelSnapshot}'
                                      '${option.quantity > 1 ? ' x${option.quantity}' : ''}'
                                      '${option.priceDeltaSnapshot != 0 ? ' (${formatRupiah(option.priceDeltaSnapshot)})' : ''}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                if (order.items[i].note != null)
                                  Padding(
                                    padding: EdgeInsets.only(top: spacing.xs),
                                    child: Text(
                                      '"${order.items[i].note}"',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(width: spacing.sm),
                          Text(
                            formatRupiah(order.items[i].lineTotal),
                            maxLines: 1,
                            style: AppTypography.price.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i != order.items.length - 1)
                      SizedBox(height: spacing.sm),
                  ],
                SizedBox(height: spacing.lg),
                Text('Pembayaran & Pengambilan', style: textTheme.titleMedium),
                SizedBox(height: spacing.sm),
                Container(
                  padding: EdgeInsets.all(spacing.md),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: radius.mdRadius,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoRow(
                        label: 'Metode Bayar',
                        value: _paymentMethodLabel(order.paymentMethod),
                      ),
                      _InfoRow(
                        label: 'Status Bayar',
                        value: _paymentStatusLabel(order.paymentStatus),
                      ),
                      _InfoRow(
                        label: 'Pengambilan',
                        value: _fulfillmentLabel(order.fulfillment),
                      ),
                      if (address != null) ...[
                        SizedBox(height: spacing.sm),
                        Text(
                          address.recipientName,
                          style: textTheme.labelLarge,
                        ),
                        if (address.phone != null)
                          Text(
                            address.phone!,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        Text(
                          [
                            address.addressLine,
                            if (address.detail != null) address.detail!,
                          ].join(', '),
                          style: textTheme.bodyMedium,
                        ),
                        if (address.note != null)
                          Text(
                            address.note!,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                      if (order.note != null) ...[
                        SizedBox(height: spacing.sm),
                        Text(
                          'Catatan: ${order.note}',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: spacing.lg),
                Text('Rincian Biaya', style: textTheme.titleMedium),
                SizedBox(height: spacing.sm),
                Container(
                  padding: EdgeInsets.all(spacing.md),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: radius.mdRadius,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _FeeRow(
                        label: 'Subtotal',
                        value: formatRupiah(order.subtotal),
                      ),
                      if (order.deliveryFee > 0)
                        _FeeRow(
                          label: 'Ongkir',
                          value: formatRupiah(order.deliveryFee),
                        ),
                      if (order.serviceFee > 0)
                        _FeeRow(
                          label: 'Biaya Layanan',
                          value: formatRupiah(order.serviceFee),
                        ),
                      SizedBox(height: spacing.sm),
                      Divider(height: 1, color: scheme.outlineVariant),
                      SizedBox(height: spacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Total Tagihan',
                              style: textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            formatRupiah(order.total),
                            style: AppTypography.price.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_errorMessage != null) ...[
                  SizedBox(height: spacing.md),
                  Container(
                    padding: EdgeInsets.all(spacing.md),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: radius.mdRadius,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: scheme.onErrorContainer,
                        ),
                        SizedBox(width: spacing.sm),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (nextAction != null) ...[
                  SizedBox(height: spacing.lg),
                  AppButton(
                    label: nextAction.label,
                    icon: Icons.check_rounded,
                    expand: true,
                    labelMaxLines: 2,
                    isLoading: _isUpdating,
                    onPressed: _isUpdating
                        ? null
                        : () => _updateStatus(nextAction.status),
                  ),
                ],
                SizedBox(height: spacing.sm),
                AppButton(
                  label: 'Tutup',
                  variant: AppButtonVariant.ghost,
                  expand: true,
                  onPressed: _isUpdating
                      ? null
                      : () => Navigator.of(context).pop(false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(top: context.spacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: context.spacing.xl * 5,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(width: context.spacing.sm),
          Expanded(child: Text(value, style: textTheme.bodySmall)),
        ],
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: context.spacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(value, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
