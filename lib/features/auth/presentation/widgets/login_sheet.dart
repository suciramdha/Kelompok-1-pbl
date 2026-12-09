import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/theme_context.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/ui/app_category_chip.dart';
import '../../../../core/ui/app_text_field.dart';
import '../providers/auth_providers.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Membuka sheet Login & Daftar.
///
/// Mengembalikan `true` saat autentikasi berhasil, `null` saat sheet ditutup
/// tanpa berhasil. [reason] tampil sebagai konteks singkat di bawah judul.
Future<bool?> showLoginSheet(BuildContext context, {String? reason}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.radius.xl),
      ),
    ),
    builder: (context) => LoginSheet(reason: reason),
  );
}

/// Sheet Login & Daftar dengan satu form yang berganti mode.
class LoginSheet extends ConsumerStatefulWidget {
  const LoginSheet({super.key, this.reason});

  /// Konteks singkat mengapa sheet dibuka, mis. dari aksi yang butuh login.
  final String? reason;

  @override
  ConsumerState<LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends ConsumerState<LoginSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _isSignUp = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  String get _title => _isSignUp ? 'Daftar Akun' : 'Masuk ke Seblak Lokuak';

  String get _submitLabel => _isSignUp ? 'Buat Akun' : 'Masuk';

  String get _modeLinkLabel =>
      _isSignUp ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar';

  void _setMode({required bool signUp}) {
    if (_submitting || _isSignUp == signUp) return;
    setState(() {
      _isSignUp = signUp;
      _errorMessage = null;
    });
  }

  void _clearError() {
    if (_errorMessage == null) return;
    setState(() => _errorMessage = null);
  }

  String? _validateName(String? value) {
    if ((value ?? '').trim().length < 3) {
      return 'Nama minimal 3 karakter.';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return 'Email wajib diisi.';
    if (!_emailPattern.hasMatch(email)) return 'Format email tidak valid.';
    return null;
  }

  String? _validatePassword(String? value) {
    if ((value ?? '').length < 6) {
      return 'Kata sandi minimal 6 karakter.';
    }
    return null;
  }

  String _errorCopy(AppFailure failure) => switch (failure) {
    AuthenticationFailed() => 'Email atau kata sandi salah.',
    AccountExists() => 'Email sudah terdaftar. Coba masuk.',
    EmailNotConfirmed() => 'Akun belum aktif. Hubungi admin warung.',
    ValidationFailed() => 'Kata sandi minimal 6 karakter.',
    NetworkFailure() =>
      'Tidak dapat terhubung. Periksa internet lalu coba lagi.',
    _ => 'Terjadi kesalahan. Coba lagi.',
  };

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final auth = ref.read(authControllerProvider.notifier);
      if (_isSignUp) {
        await auth.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          fullName: _nameController.text.trim(),
        );
      } else {
        await auth.signInWithPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() => _errorMessage = _errorCopy(failure));
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final reason = widget.reason?.trim();

    return AnimatedPadding(
      duration: context.motion.fast,
      curve: context.motion.standard,
      padding: EdgeInsets.only(bottom: keyboard),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.md,
          spacing.lg,
          spacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Center(
                child: Container(
                  width: spacing.marginLg + spacing.xs,
                  height: spacing.xs,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: radius.fullRadius,
                  ),
                ),
              ),
            ),
            SizedBox(height: spacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(spacing.sm),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: radius.mdRadius,
                  ),
                  child: ExcludeSemantics(
                    child: Icon(
                      _isSignUp
                          ? Icons.person_add_alt_1_rounded
                          : Icons.login_rounded,
                      color: scheme.primary,
                    ),
                  ),
                ),
                SizedBox(width: spacing.md),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: spacing.xs),
                    child: Semantics(
                      header: true,
                      child: Text(_title, style: textTheme.titleLarge),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).pop(),
                  tooltip: 'Tutup',
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            if (reason != null && reason.isNotEmpty) ...[
              SizedBox(height: spacing.sm),
              Text(
                reason,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            SizedBox(height: spacing.lg),
            Wrap(
              spacing: spacing.sm,
              runSpacing: spacing.sm,
              children: [
                AppCategoryChip(
                  label: 'Masuk',
                  selected: !_isSignUp,
                  onTap: _submitting ? () {} : () => _setMode(signUp: false),
                ),
                AppCategoryChip(
                  label: 'Daftar',
                  selected: _isSignUp,
                  onTap: _submitting ? () {} : () => _setMode(signUp: true),
                ),
              ],
            ),
            SizedBox(height: spacing.lg),
            AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_isSignUp) ...[
                      AppTextField(
                        controller: _nameController,
                        focusNode: _nameFocus,
                        label: 'Nama Lengkap',
                        leadingIcon: Icons.person_outline_rounded,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        textCapitalization: TextCapitalization.words,
                        enabled: !_submitting,
                        validator: _validateName,
                        onChanged: (_) => _clearError(),
                      ),
                      SizedBox(height: spacing.md),
                    ],
                    AppTextField(
                      controller: _emailController,
                      focusNode: _emailFocus,
                      label: 'Email',
                      leadingIcon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: _isSignUp
                          ? TextInputAction.next
                          : TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      enabled: !_submitting,
                      validator: _validateEmail,
                      onChanged: (_) => _clearError(),
                      onFieldSubmitted: _isSignUp ? null : _submit,
                    ),
                    SizedBox(height: spacing.md),
                    AppTextField(
                      controller: _passwordController,
                      focusNode: _passwordFocus,
                      label: 'Kata Sandi',
                      leadingIcon: Icons.lock_outline_rounded,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: [
                        _isSignUp
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      enabled: !_submitting,
                      validator: _validatePassword,
                      onChanged: (_) => _clearError(),
                      onFieldSubmitted: _submit,
                    ),
                  ],
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              SizedBox(height: spacing.md),
              Semantics(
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
                          _errorMessage!,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            SizedBox(height: spacing.lg),
            AppButton(
              label: _submitLabel,
              icon: _isSignUp
                  ? Icons.person_add_alt_1_rounded
                  : Icons.login_rounded,
              expand: true,
              isLoading: _submitting,
              onPressed: _submit,
            ),
            SizedBox(height: spacing.sm),
            AppButton(
              label: _modeLinkLabel,
              variant: AppButtonVariant.ghost,
              expand: true,
              labelMaxLines: 2,
              onPressed: _submitting
                  ? null
                  : () => _setMode(signUp: !_isSignUp),
            ),
          ],
        ),
      ),
    );
  }
}
