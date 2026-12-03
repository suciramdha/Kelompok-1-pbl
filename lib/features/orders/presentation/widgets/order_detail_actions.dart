import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../models/order_record.dart';

/// Dua aksi vertikal di bawah halaman Detail Pesanan.
class OrderDetailActions extends StatelessWidget {
  const OrderDetailActions({
    super.key,
    required this.status,
    required this.onPrimaryAction,
    required this.onHelp,
  });

  final OrderStatus status;
  final VoidCallback onPrimaryAction;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final active = status.isActive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          label: active ? 'Perbarui Status' : 'Pesan Lagi',
          icon: active ? Icons.refresh_rounded : Icons.restart_alt_rounded,
          onPressed: onPrimaryAction,
          expand: true,
          labelMaxLines: 2,
        ),
        SizedBox(height: spacing.md),
        AppButton(
          label: 'Butuh Bantuan? Hubungi CS',
          icon: Icons.support_agent_rounded,
          variant: AppButtonVariant.neutral,
          onPressed: onHelp,
          expand: true,
          labelMaxLines: 2,
        ),
      ],
    );
  }
}
