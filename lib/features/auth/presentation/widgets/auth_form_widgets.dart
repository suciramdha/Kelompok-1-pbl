import 'package:flutter/material.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/ui/app_text_field.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateAuthName(String? value) {
  if ((value ?? '').trim().length < 3) {
    return 'Nama minimal 3 karakter.';
  }
  return null;
}

String? validateAuthEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Email wajib diisi.';
  if (!_emailPattern.hasMatch(email)) return 'Format email tidak valid.';
  return null;
}

String? validateLoginPassword(String? value) {
  if ((value ?? '').isEmpty) return 'Kata sandi wajib diisi.';
  return null;
}

String? validateRegisterPassword(String? value) {
  if ((value ?? '').length < 8) {
    return 'Kata sandi minimal 8 karakter.';
  }
  return null;
}

String authFailureCopy(AppFailure failure, {required bool isRegister}) =>
    switch (failure) {
      AuthenticationFailed() => 'Email atau kata sandi salah.',
      AccountExists() => 'Email sudah terdaftar. Coba masuk.',
      EmailNotConfirmed() =>
        isRegister
            ? 'Akun dibuat. Cek email untuk mengaktifkan akun, lalu masuk.'
            : 'Akun belum aktif. Hubungi admin warung.',
      ValidationFailed() =>
        isRegister
            ? 'Kata sandi minimal 8 karakter.'
            : 'Kata sandi minimal 6 karakter.',
      NetworkFailure() =>
        'Tidak dapat terhubung. Periksa internet lalu coba lagi.',
      _ => 'Terjadi kesalahan. Coba lagi.',
    };

/// Kepala halaman auth; tombol kembali melayang agar logo dan judul tidak terdorong.
class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    this.onBack,
    this.backEnabled = true,
  });

  final String title;

  /// `null` pada Login karena login wajib dan tidak ada tujuan kembali.
  final VoidCallback? onBack;

  /// Tombol kembali tetap tampil tetapi nonaktif saat form dikirim.
  final bool backEnabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: spacing.xl * 2,
                height: spacing.xl * 2,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: radius.mdRadius,
                ),
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.local_fire_department_rounded,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ),
            SizedBox(height: spacing.md),
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.headlineLarge,
              ),
            ),
          ],
        ),
        if (onBack != null)
          Positioned(
            top: 0,
            left: 0,
            child: IconButton(
              onPressed: backEnabled ? onBack : null,
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
      ],
    );
  }
}

/// Field kata sandi dengan toggle lihat/sembunyikan.
class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.focusNode,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFieldSubmitted;
  final bool enabled;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscured = true;

  void _toggleObscured() {
    setState(() => _obscured = !_obscured);
    // IconButton mengambil fokus saat diketuk; kembalikan ke field supaya
    // pengguna bisa langsung lanjut mengetik tanpa mengetuk field lagi.
    widget.focusNode?.requestFocus();
    final text = widget.controller.text;
    widget.controller.selection = TextSelection.collapsed(offset: text.length);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppTextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      label: widget.label,
      hintText: widget.hintText,
      leadingIcon: Icons.lock_outline_rounded,
      obscureText: _obscured,
      // visiblePassword: tanpa ini field kata sandi di web bisa kehilangan
      // koneksi input sesudah validasi, ketikan tidak masuk.
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      // Tanpa autofillHints password/newPassword: di web hint itu membuat
      // DOM password input/password manager memutus koneksi input sesudah
      // validasi, ketikan tidak masuk. Trade-off: password manager tidak
      // lagi ditawari mengisi/menyimpan kata sandi dari field ini.
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      enabled: widget.enabled,
      suffix: IconButton(
        onPressed: widget.enabled ? _toggleObscured : null,
        tooltip: _obscured ? 'Lihat kata sandi' : 'Sembunyikan kata sandi',
        icon: Icon(
          _obscured ? Icons.visibility_off_rounded : Icons.visibility_rounded,
          color: widget.enabled
              ? scheme.onSurfaceVariant
              : scheme.onSurfaceVariant.withValues(alpha: 0.38),
        ),
      ),
    );
  }
}

/// Banner error server di bawah form, dibaca sebagai live region.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.all(spacing.md),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: radius.baseRadius,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.error_outline_rounded,
                color: scheme.onErrorContainer,
              ),
            ),
            SizedBox(width: spacing.sm),
            Expanded(
              child: Text(
                message,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner info setelah daftar saat email belum terkonfirmasi.
class AuthInfoBanner extends StatelessWidget {
  const AuthInfoBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final statusColors = context.statusColors;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.all(spacing.md),
        decoration: BoxDecoration(
          color: statusColors.successContainer,
          borderRadius: radius.baseRadius,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.info_outline_rounded,
                color: statusColors.onSuccessContainer,
              ),
            ),
            SizedBox(width: spacing.sm),
            Expanded(
              child: Text(
                message,
                style: textTheme.bodySmall?.copyWith(
                  color: statusColors.onSuccessContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pemisah "atau masuk dengan" / "atau daftar dengan".
class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Row(
      children: [
        const Expanded(child: Divider()),
        SizedBox(width: spacing.md),
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        SizedBox(width: spacing.md),
        const Expanded(child: Divider()),
      ],
    );
  }
}

/// Tombol Google selalu nonaktif karena OAuth belum tersedia.
class AuthGoogleButton extends StatelessWidget {
  const AuthGoogleButton({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: label,
      variant: AppButtonVariant.neutral,
      expand: true,
      onPressed: null,
    );
  }
}

/// Baris bawah "Belum punya akun?" + tautan tebal ke halaman lawan.
class AuthBottomSwitch extends StatelessWidget {
  const AuthBottomSwitch({
    super.key,
    required this.prompt,
    required this.linkLabel,
    required this.onLink,
  });

  final String prompt;
  final String linkLabel;

  /// `null` saat form sedang dikirim.
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: spacing.xs,
      children: [
        Text(
          prompt,
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        TextButton(
          onPressed: onLink,
          style: TextButton.styleFrom(
            foregroundColor: scheme.primary,
            textStyle: textTheme.labelLarge,
            padding: EdgeInsets.symmetric(horizontal: spacing.sm),
          ),
          child: Text(linkLabel),
        ),
      ],
    );
  }
}
