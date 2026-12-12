import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_text_field.dart';
import '../../../../core/utils/phone_validator.dart';
import 'cart_section_card.dart';

/// Section kontak checkout: nomor handphone/WhatsApp wajib untuk dihubungi penjual.
class CartPhoneCard extends StatelessWidget {
  const CartPhoneCard({super.key, required this.controller, this.focusNode});

  final TextEditingController controller;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return CartSectionCard(
      icon: Icons.call_rounded,
      title: 'Kontak Kamu',
      gap: context.spacing.sm,
      children: [
        AppTextField(
          controller: controller,
          focusNode: focusNode,
          label: 'Nomor Handphone / WhatsApp',
          labelTrailing: Text(
            'Wajib diisi',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          leadingIcon: Icons.call_rounded,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumber],
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: validateIndonesianPhone,
          helperText:
              'Nomor ini dipakai penjual untuk menghubungi Anda soal pesanan.',
        ),
      ],
    );
  }
}
