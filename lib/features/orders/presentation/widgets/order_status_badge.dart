import 'package:flutter/material.dart';

import '../../../../core/ui/app_badge.dart';
import '../models/order_record.dart';

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final (tone, icon) = switch (status) {
      OrderStatus.confirmed ||
      OrderStatus.cooking ||
      OrderStatus.ready ||
      OrderStatus.delivering => (AppBadgeTone.secondary, null),
      OrderStatus.completed => (
        AppBadgeTone.neutral,
        Icons.check_circle_outline_rounded,
      ),
      OrderStatus.cancelled => (AppBadgeTone.danger, Icons.cancel_outlined),
    };

    final compactLabel = switch (status) {
      OrderStatus.confirmed => 'Konfirmasi',
      OrderStatus.cooking => 'Dimasak',
      OrderStatus.ready => 'Siap Ambil',
      OrderStatus.delivering => 'Dikirim',
      OrderStatus.completed => 'Selesai',
      OrderStatus.cancelled => 'Batal',
    };

    return Semantics(
      label: status.label,
      container: true,
      excludeSemantics: true,
      child: AppBadge(
        label: largeText ? compactLabel : status.label,
        tone: tone,
        icon: icon,
      ),
    );
  }
}
