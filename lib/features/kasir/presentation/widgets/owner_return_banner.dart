import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../owner/presentation/widgets/owner_widgets.dart';

/// Jalan kembali dari Mode Kasir ke dashboard owner. Hanya tampil untuk
/// akun owner; kasir biasa tidak melihat banner ini.
class OwnerReturnBanner extends ConsumerWidget {
  const OwnerReturnBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session?.role != UserRole.owner) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: EdgeInsets.fromLTRB(
        context.spacing.margin,
        context.spacing.md,
        context.spacing.margin,
        0,
      ),
      padding: EdgeInsets.all(context.spacing.md),
      decoration: BoxDecoration(
        color: OwnerPalette.drawer,
        borderRadius: context.radius.mdRadius,
        border: Border.all(color: OwnerPalette.drawer),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 360 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3;
          final copy = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.admin_panel_settings_rounded, color: Colors.white),
              SizedBox(width: context.spacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mode Kasir Owner',
                      style: textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Kembali untuk mengelola menu, laporan, dan outlet.',
                      style: textTheme.bodySmall?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          );
          final button = AppButton(
            label: 'Kembali ke Owner',
            icon: Icons.arrow_back_rounded,
            variant: AppButtonVariant.primary,
            expand: stacked,
            onPressed: () => context.go(AppRoutes.owner),
          );
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                copy,
                SizedBox(height: context.spacing.md),
                button,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: copy),
              SizedBox(width: context.spacing.md),
              button,
            ],
          );
        },
      ),
    );
  }
}
