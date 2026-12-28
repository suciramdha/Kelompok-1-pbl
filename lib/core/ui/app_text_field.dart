import 'package:flutter/material.dart';

import '../../app/theme/theme_context.dart';

/// Field group lengkap untuk form: baris label, input, dan helper/error.
///
/// Memakai [TextFormField] sehingga [validator] berjalan di dalam [Form].
/// Label [labelTrailing] biasanya berisi aksi kecil (mis. "Lupa kata sandi").
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.leadingIcon,
    this.suffix,
    this.labelTrailing,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.validator,
    this.onChanged,
    this.readOnly = false,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.maxLength,
    this.helperText,
    this.focusNode,
    this.onFieldSubmitted,
    this.autovalidateMode,
    this.minLines,
    this.maxLines = 1,
    this.minHeight = 48,
    this.horizontalPadding,
    this.verticalPadding,
    this.borderRadius,
    this.isDense = false,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;

  /// Ikon dekoratif di kiri input; tidak dibacakan ke screen reader.
  final IconData? leadingIcon;

  /// Aksi di kanan input, mis. toggle visibilitas kata sandi.
  final Widget? suffix;

  /// Slot di kanan baris label.
  final Widget? labelTrailing;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final bool enabled;
  final TextCapitalization textCapitalization;
  final bool obscureText;

  /// Bila diisi, counter karakter bawaan disembunyikan (tanpa counter palsu).
  final int? maxLength;

  /// Teks bantuan di bawah input; tertimpa oleh pesan validasi saat error.
  final String? helperText;
  final FocusNode? focusNode;

  /// Dipanggil saat aksi IME (mis. "done") ditekan pada field ini.
  final VoidCallback? onFieldSubmitted;

  /// Validasi otomatis level field; tanpa nilai mengikuti [Form].
  final AutovalidateMode? autovalidateMode;

  /// Jumlah baris minimum saat field multiline; `null` mengikuti satu baris.
  final int? minLines;

  /// Jumlah baris maksimum; nilai 1 mempertahankan perilaku field satu baris.
  final int maxLines;

  /// Tinggi minimum input. Bawaan 48; owner dapat memakai ukuran khusus.
  final double minHeight;

  /// Padding isi horizontal/vertikal. Null memakai token spacing bawaan.
  final double? horizontalPadding;
  final double? verticalPadding;

  /// Radius border khusus. Null memakai radius tema bersama.
  final double? borderRadius;

  /// Dekorasi rapat; owner memakainya agar tinggi field sesuai tokennya.
  final bool isDense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final effectiveForeground = (readOnly || !enabled)
        ? scheme.onSurfaceVariant
        : scheme.onSurface;

    final labelText = Text(
      label,
      style: textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
    );

    final Widget labelRow;
    if (labelTrailing == null) {
      labelRow = labelText;
    } else if (textScale > 1.5) {
      labelRow = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          labelText,
          SizedBox(height: spacing.xs),
          labelTrailing!,
        ],
      );
    } else {
      labelRow = Row(
        children: [
          Expanded(child: labelText),
          SizedBox(width: spacing.sm),
          labelTrailing!,
        ],
      );
    }

    final effectiveBorderRadius = borderRadius == null
        ? radius.baseRadius
        : BorderRadius.circular(borderRadius!);
    final border = OutlineInputBorder(
      borderRadius: effectiveBorderRadius,
      borderSide: BorderSide(color: scheme.outlineVariant),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        labelRow,
        SizedBox(height: spacing.xs),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: TextFormField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            readOnly: readOnly,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            autofillHints: autofillHints,
            validator: validator,
            autovalidateMode: autovalidateMode,
            onChanged: onChanged,
            onFieldSubmitted: onFieldSubmitted == null
                ? null
                : (_) => onFieldSubmitted!(),
            textCapitalization: textCapitalization,
            obscureText: obscureText,
            maxLength: maxLength,
            minLines: minLines,
            maxLines: maxLines,
            style: textTheme.bodyMedium?.copyWith(color: effectiveForeground),
            decoration: InputDecoration(
              isDense: isDense,
              constraints: BoxConstraints(minHeight: minHeight),
              hintText: hintText,
              hintStyle: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              filled: true,
              fillColor: scheme.surfaceContainerLow,
              contentPadding: EdgeInsets.only(
                left: leadingIcon == null ? horizontalPadding ?? spacing.lg : 0,
                right: horizontalPadding ?? spacing.lg,
                top: verticalPadding ?? spacing.md,
                bottom: verticalPadding ?? spacing.md,
              ),
              counterText: maxLength == null ? null : '',
              helperText: helperText,
              helperMaxLines: 3,
              helperStyle: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
              errorMaxLines: 3,
              prefixIcon: leadingIcon == null
                  ? null
                  : ExcludeSemantics(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: spacing.sm),
                        child: Icon(
                          leadingIcon,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
              prefixIconConstraints: BoxConstraints(
                minWidth: 40,
                minHeight: minHeight,
              ),
              suffixIcon: suffix,
              suffixIconConstraints: suffix == null
                  ? null
                  : const BoxConstraints(minWidth: 48, minHeight: 48),
              border: border,
              enabledBorder: border,
              focusedBorder: OutlineInputBorder(
                borderRadius: effectiveBorderRadius,
                borderSide: BorderSide(
                  color: scheme.secondaryContainer,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: effectiveBorderRadius,
                borderSide: BorderSide(color: scheme.error),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: effectiveBorderRadius,
                borderSide: BorderSide(color: scheme.error, width: 2),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: effectiveBorderRadius,
                borderSide: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
