import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/constants/remote_images.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../../shared/widgets/order_item_row.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../../../orders/domain/entities/placed_order_item.dart';
import '../../../profile/presentation/widgets/profile_initials.dart';

/// Label status gabungan kasir dari status pesanan + status bayar.
String kasirOrderStatusLabel(PlacedOrder order) {
  return switch (order.status) {
    'cancelled' => 'Dibatalkan',
    'completed' => 'Selesai',
    'ready' => 'Siap Ambil',
    'delivering' => 'Diantar',
    'cooking' => 'Sedang Dimasak',
    'confirmed' => order.isPaid ? 'Menunggu Dimasak' : 'Menunggu Bayar',
    _ => order.status,
  };
}

const _monthShortNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Waktu relatif singkat; pesanan kemarin atau lebih lama memakai tanggal
/// absolut agar riwayat lintas hari mudah dibedakan.
String kasirRelativeTimeLabel(DateTime createdAt) {
  final diff = DateTime.now().difference(createdAt);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  return kasirAbsoluteTimeLabel(createdAt);
}

/// Tanggal dan jam lokal untuk catatan riwayat.
String kasirAbsoluteTimeLabel(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${_monthShortNames[local.month - 1]} ${local.year}, $hour.$minute';
}

bool kasirCanConfirmPayment(PlacedOrder order) {
  return order.status != 'cancelled' &&
      (order.paymentStatus == 'unpaid' ||
          order.paymentStatus == 'waiting_confirmation');
}

int? _kasirSpiceLevel(PlacedOrderItem item) {
  for (final option in item.options) {
    if (option.groupLabelSnapshot != 'Tingkat Kepedasan') continue;
    final match = RegExp(r'\d+').firstMatch(option.optionLabelSnapshot);
    final level = match == null ? null : int.tryParse(match.group(0)!);
    if (level != null) return level;
  }
  return null;
}

/// Pill status kasir; label dan ikon dibaca screen reader, bukan warna saja.
class KasirOrderStatusPill extends StatelessWidget {
  const KasirOrderStatusPill({super.key, required this.order});

  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final statusColors = context.statusColors;
    final label = kasirOrderStatusLabel(order);

    final (background, foreground, icon) = switch (label) {
      'Menunggu Bayar' => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
        Icons.hourglass_top_rounded,
      ),
      'Sedang Dimasak' => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        Icons.soup_kitchen_rounded,
      ),
      'Menunggu Dimasak' => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.hourglass_top_rounded,
      ),
      'Siap Ambil' => (
        statusColors.successContainer,
        statusColors.onSuccessContainer,
        Icons.storefront_rounded,
      ),
      'Diantar' => (
        scheme.secondaryFixed,
        scheme.onSecondaryFixedVariant,
        Icons.delivery_dining_outlined,
      ),
      'Selesai' => (
        statusColors.successContainer,
        statusColors.onSuccessContainer,
        Icons.check_circle_outline_rounded,
      ),
      'Dibatalkan' => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.cancel_outlined,
      ),
      _ => (
        scheme.surfaceContainer,
        scheme.onSurfaceVariant,
        Icons.receipt_long_outlined,
      ),
    };

    return Semantics(
      label: 'Status pesanan: $label',
      container: true,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.sm,
          vertical: spacing.xs,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: context.radius.fullRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(icon, size: spacing.lg, color: foreground),
            ),
            SizedBox(width: spacing.xs),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu satu pesanan untuk papan kasir: meta, pemesan + total, item, aksi.
class KasirOrderCard extends StatelessWidget {
  const KasirOrderCard({
    super.key,
    required this.order,
    required this.onDetail,
    this.onConfirmPayment,
    this.isConfirmingPayment = false,
  });

  final PlacedOrder order;
  final VoidCallback onDetail;

  /// Null bila pembayaran tidak bisa dikonfirmasi dari kartu ini.
  final VoidCallback? onConfirmPayment;
  final bool isConfirmingPayment;

  String get _orderCode =>
      order.orderNumber.isNotEmpty ? '#${order.orderNumber}' : '#${order.id}';

  String get _recipientName {
    final customer = order.customerName?.trim();
    final customerName = customer == null || customer.isEmpty ? null : customer;
    if (order.fulfillment != 'delivery') {
      return customerName ?? 'Pelanggan';
    }
    final recipient = order.address?.recipientName.trim() ?? '';
    if (recipient.isNotEmpty) return recipient;
    return customerName ?? 'Pelanggan';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackActions = width < 360 || textScale > 1.3;
    final stackMeta = textScale > 1.3;
    final stackTotal = width < 360 || textScale > 1.5;
    final avatarSize = spacing.xl + spacing.lg;

    final visibleItems = order.items.take(3).toList();
    final hiddenCount = order.items.length > visibleItems.length
        ? order.items.length - visibleItems.length
        : 0;
    final isDelivery = order.fulfillment == 'delivery';

    final detailButton = AppButton(
      label: 'Detail Pesanan',
      icon: Icons.visibility_outlined,
      variant: AppButtonVariant.neutral,
      expand: true,
      labelMaxLines: 1,
      padding: EdgeInsets.symmetric(
        horizontal: spacing.md,
        vertical: spacing.sm,
      ),
      onPressed: onDetail,
    );

    final Widget? confirmButton = onConfirmPayment == null
        ? null
        : AppButton(
            label: 'Konfirmasi Bayar',
            icon: Icons.payments_outlined,
            expand: true,
            labelMaxLines: 1,
            padding: EdgeInsets.symmetric(
              horizontal: spacing.md,
              vertical: spacing.sm,
            ),
            isLoading: isConfirmingPayment,
            onPressed: isConfirmingPayment ? null : onConfirmPayment,
          );

    final Widget actions;
    if (confirmButton == null) {
      actions = detailButton;
    } else if (stackActions) {
      actions = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          confirmButton,
          SizedBox(height: spacing.sm),
          detailButton,
        ],
      );
    } else {
      actions = Row(
        children: [
          Expanded(flex: 12, child: detailButton),
          SizedBox(width: spacing.sm),
          Expanded(flex: 13, child: confirmButton),
        ],
      );
    }

    final codePill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.sm,
        vertical: spacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: radius.baseRadius,
      ),
      child: Text(
        _orderCode,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    );

    final timeRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Icon(
            Icons.schedule_rounded,
            size: spacing.md,
            color: scheme.onSurfaceVariant,
          ),
        ),
        SizedBox(width: spacing.xs),
        Text(
          kasirRelativeTimeLabel(order.createdAt),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );

    final meta = stackMeta
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: codePill,
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.xs),
              timeRow,
              SizedBox(height: spacing.xs),
              Align(
                alignment: Alignment.centerLeft,
                child: KasirOrderStatusPill(order: order),
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 5,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: codePill,
                    ),
                  ),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: KasirOrderStatusPill(order: order),
                  ),
                ],
              ),
              SizedBox(height: spacing.xs),
              timeRow,
            ],
          );

    final totalAmount = Text(
      formatRupiah(order.total),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.price.copyWith(
        color: order.status == 'cancelled'
            ? scheme.onSurfaceVariant
            : scheme.primary,
      ),
    );

    final totalColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'Total Tagihan',
          maxLines: 1,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        SizedBox(height: spacing.xs),
        totalAmount,
      ],
    );

    final personRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: avatarSize,
          height: avatarSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primaryFixed,
            shape: BoxShape.circle,
          ),
          child: ExcludeSemantics(
            child: Text(
              profileInitials(_recipientName),
              style: textTheme.labelLarge?.copyWith(
                color: scheme.onPrimaryFixedVariant,
              ),
            ),
          ),
        ),
        SizedBox(width: spacing.md),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _recipientName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium,
              ),
              SizedBox(height: spacing.xs),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      isDelivery
                          ? Icons.delivery_dining_outlined
                          : Icons.storefront_outlined,
                      size: spacing.md + spacing.xs,
                      color: scheme.secondary,
                    ),
                  ),
                  SizedBox(width: spacing.xs),
                  Flexible(
                    child: Text(
                      isDelivery
                          ? 'Diantar ke Alamat'
                          : 'Ambil Sendiri di Outlet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (!stackTotal) ...[SizedBox(width: spacing.sm), totalColumn],
      ],
    );

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: radius.lgRadius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: context.elevation.card,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          meta,
          SizedBox(height: spacing.md),
          personRow,
          if (stackTotal) ...[
            SizedBox(height: spacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    'Total Tagihan',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                SizedBox(width: spacing.sm),
                totalAmount,
              ],
            ),
          ],
          SizedBox(height: spacing.md),
          if (visibleItems.isEmpty)
            Container(
              padding: EdgeInsets.all(spacing.md),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: radius.mdRadius,
              ),
              child: Text(
                'Tidak ada item pada pesanan ini.',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else ...[
            for (var index = 0; index < visibleItems.length; index++) ...[
              OrderItemRow(
                name: visibleItems[index].nameSnapshot,
                quantity: visibleItems[index].quantity,
                imageUrl: RemoteImages.dish(
                  visibleItems[index].menuImageUrl ??
                      visibleItems[index].menuSlug ??
                      '',
                  width: 200,
                  height: 200,
                ),
                optionLines: [
                  for (final option in visibleItems[index].options)
                    (
                      label: option.groupLabelSnapshot,
                      value:
                          '${option.optionLabelSnapshot}'
                          '${option.quantity > 1 ? ' x${option.quantity}' : ''}',
                    ),
                ],
                note: visibleItems[index].note,
                lineTotal: visibleItems[index].lineTotal,
                spiceLevel: _kasirSpiceLevel(visibleItems[index]),
                dimmedPrice: order.status == 'cancelled',
              ),
              if (index != visibleItems.length - 1)
                SizedBox(height: spacing.sm),
            ],
            if (hiddenCount > 0)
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
                    label: Text('+$hiddenCount menu lainnya'),
                  ),
                ),
              ),
          ],
          SizedBox(height: spacing.md),
          actions,
        ],
      ),
    );
  }
}
