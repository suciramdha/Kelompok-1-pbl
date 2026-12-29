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

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _submitting = false;
  bool _submitAttempted = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_errorMessage == null) return;
    setState(() => _errorMessage = null);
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
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .signInWithPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _errorMessage = authFailureCopy(failure, isRegister: false),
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
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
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
                            // Error baru tampil sesudah klik Masuk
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
                                const AuthHeader(
                                  title: 'Masuk ke Seblak Lokuak',
                                ),
                                SizedBox(height: spacing.xl),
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
                                  onChanged: (_) => _clearError(),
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
                                  hintText: 'Masukkan kata sandi',
                                  textInputAction: TextInputAction.done,
                                  enabled: !_submitting,
                                  validator: validateLoginPassword,
                                  onChanged: (_) => _clearError(),
                                  onFieldSubmitted: _submit,
                                ),
                                SizedBox(height: spacing.xs),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: null,
                                    style: TextButton.styleFrom(
                                      foregroundColor: scheme.primary,
                                      textStyle: textTheme.labelMedium,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: spacing.sm,
                                      ),
                                    ),
                                    child: const Text('Lupa Kata Sandi?'),
                                  ),
                                ),
                                if (_errorMessage != null) ...[
                                  SizedBox(height: spacing.md),
                                  AuthErrorBanner(message: _errorMessage!),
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
                                    label: 'Masuk',
                                    expand: true,
                                    isLoading: _submitting,
                                    onPressed: _submit,
                                  ),
                                ),
                                SizedBox(height: spacing.xl),
                                const AuthDivider(label: 'atau masuk dengan'),
                                SizedBox(height: spacing.lg),
                                const AuthGoogleButton(
                                  label: 'Lanjutkan dengan Google',
                                ),
                                SizedBox(height: spacing.xl),
                                const Spacer(),
                                AuthBottomSwitch(
                                  prompt: 'Belum punya akun?',
                                  linkLabel: 'Daftar sekarang',
                                  onLink: _submitting
                                      ? null
                                      : () => context.push(AppRoutes.register),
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
