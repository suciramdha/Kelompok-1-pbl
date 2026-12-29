import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/ui/app_text_field.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_form_widgets.dart';

const _maxContentWidth = 600.0;

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _submitting = false;
  bool _submitAttempted = false;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _clearMessages() {
    if (_errorMessage == null && _infoMessage == null) return;
    setState(() {
      _errorMessage = null;
      _infoMessage = null;
    });
  }

  String? _validateConfirm(String? value) {
    final confirm = value ?? '';
    if (confirm.isEmpty) return 'Konfirmasi kata sandi wajib diisi.';
    if (confirm != _passwordController.text) {
      return 'Konfirmasi kata sandi tidak sama.';
    }
    return null;
  }

  void _backToLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_submitAttempted) {
      setState(() => _submitAttempted = true);
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .signUp(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            fullName: _nameController.text.trim(),
          );
    } on EmailNotConfirmed {
      if (!mounted) return;
      setState(
        () => _infoMessage =
            'Akun dibuat. Cek email untuk mengaktifkan akun, lalu masuk.',
      );
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _errorMessage = authFailureCopy(failure, isRegister: true),
      );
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
    final spacing = context.spacing;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _maxContentWidth,
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          spacing.marginMd,
                          spacing.xl,
                          spacing.marginMd,
                          spacing.xl,
                        ),
                        child: AutofillGroup(
                          child: Form(
                            key: _formKey,
                            // Error baru tampil sesudah klik Daftar
                            // pertama; sesudah itu validasi live saat
                            // memperbaiki. Fokus tidak dipindah
                            // programatik sesudah validasi gagal karena
                            // itu memutus editing input web.
                            autovalidateMode: _submitAttempted
                                ? AutovalidateMode.onUserInteraction
                                : AutovalidateMode.disabled,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Spacer(),
                                AuthHeader(
                                  title: 'Buat Akun Baru',
                                  onBack: _backToLogin,
                                  backEnabled: !_submitting,
                                ),
                                SizedBox(height: spacing.xl),
                                AppTextField(
                                  controller: _nameController,
                                  focusNode: _nameFocus,
                                  label: 'Nama Lengkap',
                                  hintText: 'Masukkan nama lengkap',
                                  leadingIcon: Icons.person_outline_rounded,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.name],
                                  textCapitalization: TextCapitalization.words,
                                  enabled: !_submitting,
                                  validator: validateAuthName,
                                  onChanged: (_) => _clearMessages(),
                                  onFieldSubmitted: () {
                                    if (!_submitting) {
                                      _emailFocus.requestFocus();
                                    }
                                  },
                                ),
                                SizedBox(height: spacing.md),
                                AppTextField(
                                  controller: _emailController,
                                  focusNode: _emailFocus,
                                  label: 'Email',
                                  hintText: 'contoh@email.com',
                                  leadingIcon: Icons.mail_outline_rounded,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  enabled: !_submitting,
                                  validator: validateAuthEmail,
                                  onChanged: (_) => _clearMessages(),
                                  onFieldSubmitted: () {
                                    if (!_submitting) {
                                      _passwordFocus.requestFocus();
                                    }
                                  },
                                ),
                                SizedBox(height: spacing.md),
                                AuthPasswordField(
                                  controller: _passwordController,
                                  focusNode: _passwordFocus,
                                  label: 'Kata Sandi',
                                  hintText: 'Minimal 8 karakter',
                                  textInputAction: TextInputAction.next,
                                  enabled: !_submitting,
                                  validator: validateRegisterPassword,
                                  onChanged: (_) => _clearMessages(),
                                  onFieldSubmitted: () {
                                    if (!_submitting) {
                                      _confirmFocus.requestFocus();
                                    }
                                  },
                                ),
                                SizedBox(height: spacing.md),
                                AuthPasswordField(
                                  controller: _confirmController,
                                  focusNode: _confirmFocus,
                                  label: 'Konfirmasi Kata Sandi',
                                  hintText: 'Ulangi kata sandi',
                                  textInputAction: TextInputAction.done,
                                  enabled: !_submitting,
                                  validator: _validateConfirm,
                                  onChanged: (_) => _clearMessages(),
                                  onFieldSubmitted: _submit,
                                ),
                                if (_errorMessage != null) ...[
                                  SizedBox(height: spacing.md),
                                  AuthErrorBanner(message: _errorMessage!),
                                ],
                                if (_infoMessage != null) ...[
                                  SizedBox(height: spacing.md),
                                  AuthInfoBanner(message: _infoMessage!),
                                ],
                                SizedBox(height: spacing.lg),
                                // ExcludeFocus: klik submit tidak boleh
                                // mencuri fokus dari field. Di web, fokus
                                // yang pindah ke tombol membuat ketikan
                                // perbaikan sesudah validasi gagal tidak
                                // masuk. Tombol tetap bisa diklik dan
                                // Enter dari field tetap submit.
                                ExcludeFocus(
                                  child: AppButton(
                                    label: 'Daftar',
                                    expand: true,
                                    isLoading: _submitting,
                                    onPressed: _submit,
                                  ),
                                ),
                                SizedBox(height: spacing.xl),
                                const AuthDivider(label: 'atau daftar dengan'),
                                SizedBox(height: spacing.lg),
                                const AuthGoogleButton(
                                  label: 'Daftar dengan Google',
                                ),
                                SizedBox(height: spacing.xl),
                                const Spacer(),
                                AuthBottomSwitch(
                                  prompt: 'Sudah punya akun?',
                                  linkLabel: 'Masuk',
                                  onLink: _submitting ? null : _backToLogin,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
