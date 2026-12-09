import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/theme_context.dart';
import '../../../core/ui/app_badge.dart';
import '../../../core/ui/app_button.dart';
import '../../auth/domain/entities/user_role.dart';
import '../../auth/presentation/providers/auth_providers.dart';

/// Lebar maksimum konten agar tetap nyaman di handphone lebar/foldable.
const double _maxContentWidth = 600;

/// Tujuan sementara role `kasir` dan `owner` setelah login.
///
/// Layar staf nyata dibangun pada tahap berikutnya; halaman ini hanya
/// menampilkan konteks akun yang sedang masuk dan aksi keluar.
class StaffPlaceholderPage extends ConsumerWidget {
  const StaffPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final radius = context.radius;
    final session = ref.watch(sessionProvider);
    final role = session?.role;

    final (title, icon) = switch (role) {
      UserRole.kasir => ('Dasbor Kasir', Icons.point_of_sale_rounded),
      UserRole.owner => ('Dasbor Owner', Icons.storefront_rounded),
      _ => ('Dasbor Staf', Icons.badge_rounded),
    };
    final roleLabel = switch (role) {
      UserRole.kasir => 'Kasir',
      UserRole.owner => 'Owner',
      _ => 'Staf',
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(spacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    child: Container(
                      padding: EdgeInsets.all(spacing.lg),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainer,
                        borderRadius: radius.xlRadius,
                      ),
                      child: ExcludeSemantics(
                        child: Icon(icon, color: scheme.primary),
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: textTheme.headlineMedium,
                    ),
                  ),
                  SizedBox(height: spacing.sm),
                  Text(
                    'Layar staf akan dibangun pada tahap berikutnya. '
                    'Sementara, kelola pesanan lewat dashboard Supabase.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: spacing.xl),
                  Container(
                    padding: EdgeInsets.all(spacing.lg),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: radius.lgRadius,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                Icons.mail_outline_rounded,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            SizedBox(width: spacing.sm),
                            Expanded(
                              child: Text(
                                session?.email ?? 'Tidak tersedia',
                                style: textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: spacing.md),
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                Icons.badge_outlined,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            SizedBox(width: spacing.sm),
                            Semantics(
                              label: 'Peran akun: $roleLabel',
                              child: ExcludeSemantics(
                                child: AppBadge(label: roleLabel),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: spacing.xl),
                  const _SignOutButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol keluar dengan state loading lokal.
///
/// Navigasi setelah keluar ditangani redirect router, bukan halaman ini.
class _SignOutButton extends ConsumerStatefulWidget {
  const _SignOutButton();

  @override
  ConsumerState<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends ConsumerState<_SignOutButton> {
  bool _isSigningOut = false;

  Future<void> _signOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Gagal keluar. Coba lagi.')),
        );
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: 'Keluar dari Akun',
      variant: AppButtonVariant.secondary,
      icon: Icons.logout_rounded,
      expand: true,
      labelMaxLines: 2,
      isLoading: _isSigningOut,
      onPressed: _signOut,
    );
  }
}
