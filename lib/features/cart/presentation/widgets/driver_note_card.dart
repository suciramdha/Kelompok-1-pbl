import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_note_field.dart';
import 'cart_section_card.dart';

/// Section catatan driver: field instruksi tambahan.
class DriverNoteCard extends StatelessWidget {
  const DriverNoteCard({
    super.key,
    required this.controller,
    required this.maxLength,
  });

  final TextEditingController controller;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return CartSectionCard(
      icon: Icons.delivery_dining_rounded,
      title: 'Catatan untuk Driver',
      gap: spacing.sm,
      children: [
        AppNoteField(
          controller: controller,
          maxLength: maxLength,
          hintText: 'Tulis instruksi tambahan bagi driver...',
          minLines: 1,
          maxLines: 1,
          showCounter: false,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }
}
