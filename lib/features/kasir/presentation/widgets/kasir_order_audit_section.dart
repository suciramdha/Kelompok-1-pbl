import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/utils/rupiah.dart';
import '../../../orders/domain/entities/payment_attempt.dart';
import '../../../orders/domain/entities/placed_order.dart';
import 'kasir_order_card.dart';
import 'kasir_order_detail_sections.dart';

String _statusLabel(String status) {
  return switch (status) {
    'confirmed' => 'Pesanan dikonfirmasi',
    'cooking' => 'Sedang dimasak',
    'ready' => 'Siap diambil',
    'delivering' => 'Sedang diantar',
    'completed' => 'Pesanan selesai',
    'cancelled' => 'Pesanan dibatalkan',
    _ => status,
  };
}

String? _cashPaymentDetail(PaymentAttempt payment) {
  final cashTendered = payment.cashTendered;
  final cashChange = payment.cashChange;
  if (payment.method != 'cash' ||
      payment.status != 'paid' ||
      cashTendered == null ||
      cashChange == null) {
    return null;
  }
  return 'Uang diterima ${formatRupiah(cashTendered)} • '
      'Kembalian ${formatRupiah(cashChange)}';
}

/// Catatan waktu nyata dari `order_status_history` dan pembayaran yang
/// terkonfirmasi. Pelaku perubahan sengaja tidak ditampilkan.
class KasirOrderAuditSection extends StatelessWidget {
  const KasirOrderAuditSection({super.key, required this.order});

  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final history = [...order.statusHistory]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final confirmedPayments = [
      for (final payment in order.payments)
        if (payment.confirmedAt != null) payment,
    ]..sort((a, b) => a.confirmedAt!.compareTo(b.confirmedAt!));

    Widget entry(String label, DateTime time, IconData icon, String? detail) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: spacing.lg, color: scheme.secondary),
          ),
          SizedBox(width: spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detail != null) ...[
                  SizedBox(height: spacing.xs),
                  Text(
                    detail,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                SizedBox(height: spacing.xs),
                Text(
                  kasirAbsoluteTimeLabel(time),
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final entries =
        <
          ({
            String label,
            DateTime time,
            IconData icon,
            String? detail,
            int sequence,
          })
        >[];
    var sequence = 0;
    for (final change in history) {
      entries.add((
        label: _statusLabel(change.toStatus),
        time: change.createdAt,
        icon: Icons.schedule_rounded,
        detail: null,
        sequence: sequence++,
      ));
    }
    for (final payment in confirmedPayments) {
      entries.add((
        label:
            'Pembayaran ${kasirPaymentMethodLabel(payment.method)} '
            'dikonfirmasi • ${formatRupiah(payment.amount)}',
        time: payment.confirmedAt!,
        icon: Icons.payments_outlined,
        detail: _cashPaymentDetail(payment),
        sequence: sequence++,
      ));
    }
    entries.sort((a, b) {
      final byTime = a.time.compareTo(b.time);
      return byTime != 0 ? byTime : a.sequence.compareTo(b.sequence);
    });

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
          Text(
            'Catatan Waktu',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: spacing.md),
          if (entries.isEmpty)
            Text(
              'Catatan waktu perubahan pesanan ini belum tersedia.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            for (var i = 0; i < entries.length; i++) ...[
              if (i > 0) SizedBox(height: spacing.md),
              entry(
                entries[i].label,
                entries[i].time,
                entries[i].icon,
                entries[i].detail,
              ),
            ],
        ],
      ),
    );
  }
}
