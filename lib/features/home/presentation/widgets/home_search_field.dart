import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';

/// Kolom pencarian menu Beranda.
///
/// Filter berjalan lokal dari katalog yang sudah termuat, jadi kolom ini
/// hanya meneruskan kata kunci ke halaman Beranda.
class HomeSearchField extends StatelessWidget {
  const HomeSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final border = OutlineInputBorder(
      borderRadius: context.radius.lgRadius,
      borderSide: BorderSide(
        color: scheme.outlineVariant.withValues(alpha: 0.7),
      ),
    );

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasQuery = value.text.trim().isNotEmpty;
        return TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          style: textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: 'Cari seblak, mie, minuman…',
            hintStyle: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: scheme.onSurfaceVariant,
            ),
            suffixIcon: hasQuery
                ? ExcludeFocus(
                    child: IconButton(
                      onPressed: onClear,
                      tooltip: 'Hapus pencarian',
                      icon: Icon(
                        Icons.close_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : null,
            filled: true,
            fillColor: scheme.surface,
            isDense: false,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: OutlineInputBorder(
              borderRadius: context.radius.lgRadius,
              borderSide: BorderSide(color: scheme.primary, width: 1.5),
            ),
          ),
        );
      },
    );
  }
}
