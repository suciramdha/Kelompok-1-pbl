import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_context.dart';
import '../../../../core/ui/app_button.dart';
import '../../../../core/ui/app_text_field.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/presentation/widgets/profile_initials.dart';
import '../../domain/entities/owner_models.dart';
import '../models/owner_stats.dart';
import '../providers/owner_providers.dart';

/// Token visual khusus owner: dasar netral bersih (A) dengan karakter
/// merah cabai dan drawer gelap Seblak Lokuak (C). Token ini sengaja tidak
/// mengubah tema global pelanggan/kasir.
abstract final class OwnerPalette {
  static const background = Color(0xFFF6F6F4);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF1F1EE);
  static const surfaceStrong = Color(0xFFE7E7E1);
  static const ink = Color(0xFF211915);
  static const inkMuted = Color(0xFF5C524B);
  static const disabledInk = Color(0xFF665B53);
  static const border = Color(0xFFDEDBD5);
  static const outline = Color(0xFF756A63);
  static const chili = Color(0xFFC8101E);
  static const chiliDark = Color(0xFF8F0D16);
  static const chiliSoft = Color(0xFFFFE9E6);
  static const drawer = Color(0xFF1D1713);
  static const drawerMuted = Color(0xFFCFC4BB);
  static const success = Color(0xFF047857);
  static const successSoft = Color(0xFFBFE8D5);
}

class OwnerThemeScope extends StatelessWidget {
  const OwnerThemeScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: OwnerPalette.chili,
      onPrimary: Colors.white,
      primaryContainer: OwnerPalette.chiliSoft,
      onPrimaryContainer: Color(0xFF7A0B12),
      primaryFixed: OwnerPalette.chiliSoft,
      primaryFixedDim: Color(0xFFFFC9C2),
      onPrimaryFixed: Color(0xFF410003),
      onPrimaryFixedVariant: Color(0xFF930010),
      secondary: OwnerPalette.ink,
      onSecondary: Colors.white,
      secondaryContainer: OwnerPalette.ink,
      onSecondaryContainer: Colors.white,
      secondaryFixed: OwnerPalette.surfaceMuted,
      secondaryFixedDim: OwnerPalette.surfaceStrong,
      onSecondaryFixed: OwnerPalette.ink,
      onSecondaryFixedVariant: OwnerPalette.inkMuted,
      tertiary: OwnerPalette.success,
      onTertiary: Colors.white,
      tertiaryContainer: OwnerPalette.successSoft,
      onTertiaryContainer: Color(0xFF064E3B),
      tertiaryFixed: OwnerPalette.successSoft,
      tertiaryFixedDim: Color(0xFFA7F3D0),
      onTertiaryFixed: Color(0xFF064E3B),
      onTertiaryFixedVariant: OwnerPalette.success,
      error: Color(0xFFBA1A1A),
      onError: Colors.white,
      errorContainer: Color(0xFFFFE3DF),
      onErrorContainer: Color(0xFF93000A),
      surface: OwnerPalette.background,
      onSurface: OwnerPalette.ink,
      surfaceDim: OwnerPalette.surfaceStrong,
      surfaceBright: OwnerPalette.surface,
      surfaceContainerLowest: OwnerPalette.surface,
      surfaceContainerLow: OwnerPalette.surface,
      surfaceContainer: OwnerPalette.surfaceMuted,
      surfaceContainerHigh: OwnerPalette.surfaceStrong,
      surfaceContainerHighest: Color(0xFFDEDED8),
      onSurfaceVariant: OwnerPalette.inkMuted,
      outline: OwnerPalette.outline,
      outlineVariant: OwnerPalette.border,
      shadow: Color(0xFF211915),
      scrim: OwnerPalette.drawer,
      inverseSurface: OwnerPalette.drawer,
      onInverseSurface: Colors.white,
      inversePrimary: Color(0xFFFFB3AC),
      surfaceTint: Colors.transparent,
    );
    final textTheme = base.textTheme.apply(
      bodyColor: OwnerPalette.ink,
      displayColor: OwnerPalette.ink,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: OwnerPalette.border),
    );
    return Theme(
      data: base.copyWith(
        colorScheme: scheme,
        scaffoldBackgroundColor: OwnerPalette.background,
        disabledColor: OwnerPalette.disabledInk,
        textTheme: textTheme,
        appBarTheme: AppBarTheme(
          backgroundColor: OwnerPalette.surface,
          foregroundColor: OwnerPalette.ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: textTheme.titleLarge?.copyWith(
            color: OwnerPalette.ink,
            fontWeight: FontWeight.w800,
          ),
          iconTheme: const IconThemeData(color: OwnerPalette.ink),
          actionsIconTheme: const IconThemeData(color: OwnerPalette.ink),
        ),
        drawerTheme: const DrawerThemeData(
          backgroundColor: OwnerPalette.drawer,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
          ),
        ),
        cardTheme: CardThemeData(
          color: OwnerPalette.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: OwnerPalette.border),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: OwnerPalette.surface,
          selectedColor: OwnerPalette.ink,
          disabledColor: OwnerPalette.surfaceStrong,
          checkmarkColor: Colors.white,
          side: const BorderSide(color: OwnerPalette.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          labelStyle: textTheme.labelLarge?.copyWith(
            color: OwnerPalette.ink,
            fontWeight: FontWeight.w700,
          ),
          secondaryLabelStyle: textTheme.labelLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: OwnerPalette.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          hintStyle: textTheme.bodyMedium?.copyWith(
            color: OwnerPalette.disabledInk,
          ),
          labelStyle: textTheme.bodyMedium?.copyWith(
            color: OwnerPalette.inkMuted,
          ),
          helperStyle: textTheme.bodySmall?.copyWith(
            color: OwnerPalette.inkMuted,
          ),
          errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
          border: inputBorder,
          enabledBorder: inputBorder,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: OwnerPalette.ink, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: scheme.error),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: scheme.error, width: 1.5),
          ),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : OwnerPalette.disabledInk,
          ),
          trackColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? OwnerPalette.chili
                : OwnerPalette.surfaceStrong,
          ),
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? OwnerPalette.surfaceStrong
                : states.contains(WidgetState.selected)
                ? OwnerPalette.chili
                : OwnerPalette.surface,
          ),
          checkColor: const WidgetStatePropertyAll(Colors.white),
          side: const BorderSide(color: OwnerPalette.outline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: OwnerPalette.chili,
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: OwnerPalette.surface,
            foregroundColor: OwnerPalette.ink,
            side: const BorderSide(color: OwnerPalette.border),
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: OwnerPalette.chiliDark,
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: OwnerPalette.ink,
            minimumSize: const Size(48, 48),
          ),
        ),
        listTileTheme: const ListTileThemeData(
          iconColor: OwnerPalette.inkMuted,
          textColor: OwnerPalette.ink,
          minTileHeight: 48,
        ),
        dividerTheme: const DividerThemeData(
          color: OwnerPalette.border,
          thickness: 1,
          space: 1,
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: OwnerPalette.chili,
          linearTrackColor: OwnerPalette.surfaceStrong,
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OwnerPalette.drawer,
          contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: OwnerPalette.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          titleTextStyle: textTheme.titleLarge?.copyWith(
            color: OwnerPalette.ink,
            fontWeight: FontWeight.w800,
          ),
          contentTextStyle: textTheme.bodyMedium?.copyWith(
            color: OwnerPalette.inkMuted,
          ),
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: OwnerPalette.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: OwnerPalette.border),
          ),
          textStyle: textTheme.bodyMedium?.copyWith(color: OwnerPalette.ink),
        ),
      ),
      child: child,
    );
  }
}

/// Hero omzet merah cabai untuk Ringkasan dan Laporan.
class OwnerHeroCard extends StatelessWidget {
  const OwnerHeroCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.spacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD71920), OwnerPalette.chiliDark],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: OwnerPalette.chili.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: IconTheme.merge(
          data: const IconThemeData(color: Colors.white),
          child: child,
        ),
      ),
    );
  }
}

enum OwnerSection {
  summary('Ringkasan', AppRoutes.owner, Icons.dashboard_rounded),
  menu('Menu', AppRoutes.ownerMenu, Icons.restaurant_menu_rounded),
  categories('Kategori', AppRoutes.ownerCategories, Icons.category_rounded),
  options('Opsi & Topping', AppRoutes.ownerOptions, Icons.tune_rounded),
  reports('Laporan Penjualan', AppRoutes.ownerReports, Icons.bar_chart_rounded),
  outlet('Pengaturan Outlet', AppRoutes.ownerOutlet, Icons.storefront_rounded);

  const OwnerSection(this.title, this.route, this.icon);

  final String title;
  final String route;
  final IconData icon;
}

class OwnerShell extends ConsumerStatefulWidget {
  const OwnerShell({
    super.key,
    required this.section,
    required this.child,
    this.title,
    this.onRefresh,
  });

  final OwnerSection section;
  final Widget child;
  final String? title;
  final VoidCallback? onRefresh;

  @override
  ConsumerState<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends ConsumerState<OwnerShell> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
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
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final session = ref.watch(sessionProvider);
    final email = session?.email?.trim();
    final displayName = _displayName(email);
    final snapshot = ref.watch(ownerSnapshotProvider).value;
    final orders = ref.watch(ownerOrdersProvider).value;
    final outletName = snapshot?.outlet?.name;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = screenWidth * 0.85 < 320 ? screenWidth * 0.85 : 320.0;
    final activeBadge = orders == null
        ? null
        : OwnerOperationalCounts.fromOrders(orders).activeOrUnpaid;
    final soldOutBadge = snapshot?.soldOutMenuCount;

    return OwnerThemeScope(
      child: Scaffold(
        backgroundColor: OwnerPalette.background,
        appBar: AppBar(
          backgroundColor: OwnerPalette.surface,
          foregroundColor: OwnerPalette.ink,
          surfaceTintColor: Colors.transparent,
          titleSpacing: 0,
          shape: Border(bottom: BorderSide(color: OwnerPalette.border)),
          leading: Builder(
            builder: (context) => IconButton(
              tooltip: 'Buka menu owner',
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          title: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title ?? widget.section.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleLarge?.copyWith(
                  color: OwnerPalette.ink,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                outletName == null || outletName.isEmpty
                    ? 'Seblak Lokuak'
                    : outletName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: OwnerPalette.inkMuted,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: widget.onRefresh ?? () => refreshOwnerData(ref),
            ),
            Padding(
              padding: EdgeInsets.only(right: spacing.margin),
              child: Semantics(
                label: 'Owner: $displayName',
                child: CircleAvatar(
                  radius: spacing.lg,
                  backgroundColor: OwnerPalette.chili,
                  foregroundColor: Colors.white,
                  child: Text(
                    profileInitials(displayName),
                    style: textTheme.labelMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        drawer: Drawer(
          backgroundColor: OwnerPalette.drawer,
          surfaceTintColor: Colors.transparent,
          width: drawerWidth,
          child: SafeArea(
            child: Column(
              children: [
                _DrawerHeader(
                  displayName: displayName,
                  email: email,
                  outletName: outletName,
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(vertical: spacing.sm),
                    children: [
                      const _DrawerGroupLabel('Operasional'),
                      _DrawerItem(
                        section: OwnerSection.summary,
                        selected: widget.section == OwnerSection.summary,
                      ),
                      _DrawerActionItem(
                        icon: Icons.point_of_sale_rounded,
                        label: 'Mode Kasir',
                        badge: activeBadge,
                        onTap: () {
                          Navigator.of(context).pop();
                          _go(context, AppRoutes.kasir);
                        },
                      ),
                      const _DrawerGroupLabel('Katalog'),
                      _DrawerItem(
                        section: OwnerSection.menu,
                        selected: widget.section == OwnerSection.menu,
                        badge: soldOutBadge,
                      ),
                      _DrawerItem(
                        section: OwnerSection.categories,
                        selected: widget.section == OwnerSection.categories,
                      ),
                      _DrawerItem(
                        section: OwnerSection.options,
                        selected: widget.section == OwnerSection.options,
                      ),
                      const _DrawerGroupLabel('Bisnis'),
                      _DrawerItem(
                        section: OwnerSection.reports,
                        selected: widget.section == OwnerSection.reports,
                      ),
                      _DrawerItem(
                        section: OwnerSection.outlet,
                        selected: widget.section == OwnerSection.outlet,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFF3A2E27)),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.md,
                    spacing.sm,
                    spacing.md,
                    spacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _DrawerGroupLabel('Akun', compact: true),
                      _DrawerActionItem(
                        icon: Icons.logout_rounded,
                        label: _signingOut ? 'Keluar…' : 'Keluar',
                        enabled: !_signingOut,
                        onTap: _signOut,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: widget.child,
      ),
    );
  }
}

void _go(BuildContext context, String route) => context.go(route);

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({
    required this.displayName,
    required this.email,
    required this.outletName,
  });

  final String displayName;
  final String? email;
  final String? outletName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(spacing.lg),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1D17), OwnerPalette.drawer],
        ),
        border: Border(bottom: BorderSide(color: Color(0xFF3A2E27))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: spacing.xl + spacing.lg,
                height: spacing.xl + spacing.lg,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: OwnerPalette.chili,
                  borderRadius: context.radius.lgRadius,
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seblak Lokuak',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      outletName == null || outletName!.isEmpty
                          ? 'Dashboard owner'
                          : outletName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: OwnerPalette.drawerMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.lg),
          Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (email != null && email!.isNotEmpty) ...[
            SizedBox(height: spacing.xs),
            Text(
              email!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: OwnerPalette.drawerMuted,
              ),
            ),
          ],
          SizedBox(height: spacing.sm),
          const OwnerBadge(label: 'Owner', tone: OwnerBadgeTone.brand),
        ],
      ),
    );
  }
}

class _DrawerGroupLabel extends StatelessWidget {
  const _DrawerGroupLabel(this.label, {this.compact = false});

  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.lg,
        compact ? spacing.xs : spacing.lg,
        spacing.lg,
        spacing.xs,
      ),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: OwnerPalette.drawerMuted,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.section,
    required this.selected,
    this.badge,
  });

  final OwnerSection section;
  final bool selected;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    return _DrawerActionItem(
      icon: section.icon,
      label: section.title,
      selected: selected,
      badge: badge,
      onTap: () {
        Navigator.of(context).pop();
        if (!selected) _go(context, section.route);
      },
    );
  }
}

class _DrawerActionItem extends StatelessWidget {
  const _DrawerActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badge,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final int? badge;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final foreground = selected ? OwnerPalette.chiliDark : Colors.white;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: spacing.sm, vertical: 2),
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: context.radius.mdRadius,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: context.radius.mdRadius,
          child: Semantics(
            button: true,
            selected: selected,
            label: badge == null || badge == 0 ? label : '$label, $badge',
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: EdgeInsets.symmetric(horizontal: spacing.md),
              decoration: BoxDecoration(
                borderRadius: context.radius.mdRadius,
                border: Border(
                  left: BorderSide(
                    color: selected ? OwnerPalette.chili : Colors.transparent,
                    width: 4,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(icon, color: foreground),
                  SizedBox(width: spacing.md),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        color: foreground,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (badge != null && badge! > 0)
                    Container(
                      constraints: const BoxConstraints(minWidth: 24),
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.sm,
                        vertical: spacing.xs,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: OwnerPalette.chili,
                        borderRadius: context.radius.fullRadius,
                      ),
                      child: Text(
                        '$badge',
                        style: textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _displayName(String? email) {
  if (email == null || email.trim().isEmpty) return 'Owner';
  final local = email.split('@').first.trim();
  final parts = local
      .split(RegExp(r'[._\-+]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'Owner';
  return parts
      .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
      .join(' ');
}

class OwnerAsyncBody<T> extends StatelessWidget {
  const OwnerAsyncBody({
    super.key,
    required this.value,
    required this.loadingLabel,
    required this.errorTitle,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;
  final String loadingLabel;
  final String errorTitle;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    final data = value.value;
    if (data != null) return builder(data);
    if (value.hasError) {
      return AppEmptyState(
        icon: Icons.error_outline_rounded,
        title: errorTitle,
        message: ownerFailureMessage(value.error!),
        actionLabel: 'Coba Lagi',
        onAction: onRetry,
      );
    }
    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            SizedBox(height: context.spacing.lg),
            Semantics(
              liveRegion: true,
              label: loadingLabel,
              child: ExcludeSemantics(child: Text(loadingLabel)),
            ),
          ],
        ),
      ),
    );
  }
}

class OwnerScrollBody extends StatelessWidget {
  const OwnerScrollBody({
    super.key,
    required this.children,
    this.onRefresh,
    this.paddingBottom,
  });

  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final double? paddingBottom;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        spacing.margin,
        spacing.lg,
        spacing.margin,
        paddingBottom ?? spacing.xl,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

class OwnerSectionTitle extends StatelessWidget {
  const OwnerSectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final heading = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 24,
          margin: EdgeInsets.only(right: context.spacing.md, top: 2),
          decoration: BoxDecoration(
            color: OwnerPalette.chili,
            borderRadius: context.radius.fullRadius,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: context.spacing.xs),
                Text(
                  subtitle!,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    if (action == null) return heading;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        if (constraints.maxWidth < 360 || scale > 1.3) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              SizedBox(height: context.spacing.sm),
              Padding(
                padding: EdgeInsets.only(left: context.spacing.md + 4),
                child: action!,
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: heading),
            SizedBox(width: context.spacing.sm),
            action!,
          ],
        );
      },
    );
  }
}

class OwnerCard extends StatelessWidget {
  const OwnerCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding ?? EdgeInsets.all(context.spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: OwnerPalette.ink.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

enum OwnerBadgeTone { neutral, brand, success, danger }

/// Badge status khusus owner dengan warna solid yang tegas: netral untuk
/// metadata, merah cabai untuk brand/perhatian, hijau untuk keadaan baik,
/// dan merah gelap untuk keadaan bermasalah. Sengaja tidak memakai pastel
/// bahasa visual lama.
class OwnerBadge extends StatelessWidget {
  const OwnerBadge({
    super.key,
    required this.label,
    this.tone = OwnerBadgeTone.neutral,
    this.icon,
  });

  final String label;
  final OwnerBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, border) = switch (tone) {
      OwnerBadgeTone.neutral => (
        OwnerPalette.surfaceStrong,
        OwnerPalette.ink,
        OwnerPalette.border,
      ),
      OwnerBadgeTone.brand => (
        OwnerPalette.chili,
        Colors.white,
        OwnerPalette.chiliDark,
      ),
      OwnerBadgeTone.success => (
        OwnerPalette.success,
        Colors.white,
        const Color(0xFF065F46),
      ),
      OwnerBadgeTone.danger => (
        OwnerPalette.chiliDark,
        Colors.white,
        const Color(0xFF650A10),
      ),
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.spacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: context.radius.fullRadius,
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            ExcludeSemantics(child: Icon(icon, size: 13, color: foreground)),
            SizedBox(width: context.spacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

OwnerBadgeTone ownerOrderStatusTone(String status) => switch (status) {
  'completed' => OwnerBadgeTone.success,
  'cancelled' => OwnerBadgeTone.danger,
  'cooking' || 'ready' || 'delivering' => OwnerBadgeTone.brand,
  _ => OwnerBadgeTone.neutral,
};

class OwnerStat {
  const OwnerStat({
    required this.label,
    required this.value,
    required this.icon,
    this.caption,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? caption;
  final VoidCallback? onTap;
}

class OwnerStatGrid extends StatelessWidget {
  const OwnerStatGrid({super.key, required this.stats});

  final List<OwnerStat> stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final columns = constraints.maxWidth >= 340 && scale <= 1.3 ? 2 : 1;
        final gap = context.spacing.sm;
        final width = columns == 1
            ? constraints.maxWidth
            : (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final stat in stats)
              SizedBox(
                width: width,
                child: _OwnerStatCard(stat: stat),
              ),
          ],
        );
      },
    );
  }
}

class _OwnerStatCard extends StatelessWidget {
  const _OwnerStatCard({required this.stat});

  final OwnerStat stat;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final spacing = context.spacing;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.md,
          vertical: spacing.sm + 2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: OwnerPalette.surfaceMuted,
                borderRadius: context.radius.mdRadius,
                border: Border.all(color: OwnerPalette.border),
              ),
              child: Icon(
                stat.icon,
                color: OwnerPalette.chiliDark,
                size: spacing.lg,
              ),
            ),
            SizedBox(width: spacing.sm + 2),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stat.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    stat.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                    ),
                  ),
                  if (stat.caption != null) ...[
                    SizedBox(height: spacing.xs),
                    Text(
                      stat.caption!,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: stat.onTap == null
          ? content
          : InkWell(onTap: stat.onTap, child: content),
    );
  }
}

class OwnerSearchField extends StatelessWidget {
  const OwnerSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
        filled: true,
        fillColor: OwnerPalette.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: OwnerPalette.ink, width: 1.5),
        ),
      ),
    );
  }
}

class OwnerChoiceChips<T> extends StatelessWidget {
  const OwnerChoiceChips({
    super.key,
    required this.values,
    required this.selected,
    required this.labelFor,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelFor;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: context.spacing.sm,
      runSpacing: context.spacing.sm,
      children: [
        for (final value in values)
          ChoiceChip(
            label: Text(labelFor(value)),
            selected: value == selected,
            showCheckmark: false,
            backgroundColor: OwnerPalette.surface,
            selectedColor: OwnerPalette.ink,
            side: BorderSide(
              color: value == selected ? OwnerPalette.ink : OwnerPalette.border,
            ),
            labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: value == selected ? Colors.white : OwnerPalette.ink,
              fontWeight: FontWeight.w800,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => onSelected(value),
          ),
      ],
    );
  }
}

class OwnerEmptyCard extends StatelessWidget {
  const OwnerEmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return OwnerCard(
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: OwnerPalette.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: OwnerPalette.chili),
          ),
          SizedBox(height: context.spacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          SizedBox(height: context.spacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: context.spacing.lg),
            AppButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}

class OwnerFormScaffold extends StatelessWidget {
  const OwnerFormScaffold({
    super.key,
    required this.title,
    required this.child,
    required this.onSave,
    required this.saving,
    this.saveLabel = 'Simpan',
    this.onBack,
  });

  final String title;
  final Widget child;
  final VoidCallback? onSave;
  final bool saving;
  final String saveLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return OwnerThemeScope(
      child: Scaffold(
        backgroundColor: OwnerPalette.background,
        appBar: AppBar(
          backgroundColor: OwnerPalette.surface,
          foregroundColor: OwnerPalette.ink,
          surfaceTintColor: Colors.transparent,
          titleSpacing: 0,
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: saving
                ? null
                : onBack ??
                      () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      },
          ),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        body: child,
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: EdgeInsets.fromLTRB(
              spacing.margin,
              spacing.md,
              spacing.margin,
              spacing.md,
            ),
            decoration: BoxDecoration(
              color: OwnerPalette.surface,
              border: Border(top: BorderSide(color: OwnerPalette.border)),
            ),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: AppButton(
                  label: saveLabel,
                  icon: Icons.save_rounded,
                  expand: true,
                  isLoading: saving,
                  onPressed: saving ? null : onSave,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class OwnerFormSection extends StatelessWidget {
  const OwnerFormSection({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return OwnerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OwnerSectionTitle(title: title, subtitle: subtitle),
          SizedBox(height: context.spacing.lg),
          ...children,
        ],
      ),
    );
  }
}

class OwnerTwoColumnFields extends StatelessWidget {
  const OwnerTwoColumnFields({
    super.key,
    required this.first,
    required this.second,
    this.minTwoColumnWidth = 294,
  });

  final Widget first;
  final Widget second;

  /// Lebar minimum area field agar dua kolom tetap nyaman dibaca.
  ///
  /// Nilai bawaan membuat viewport 360 dp ke atas memakai dua kolom,
  /// sedangkan 320 dp kembali satu kolom. Pasangan berlabel panjang dapat
  /// memakai ambang lebih tinggi, misalnya 324 dp untuk viewport 390 dp.
  final double minTwoColumnWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final twoColumns =
            constraints.maxWidth >= minTwoColumnWidth && scale <= 1.3;
        if (!twoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, ownerFieldGap(context), second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            SizedBox(width: context.spacing.md),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

class OwnerSwitchTile extends StatelessWidget {
  const OwnerSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.spacing.xs),
      child: Material(
        color: OwnerPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: OwnerPalette.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: SwitchListTile.adaptive(
          contentPadding: EdgeInsets.symmetric(horizontal: context.spacing.md),
          title: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: OwnerPalette.inkMuted),
                ),
          activeThumbColor: Colors.white,
          activeTrackColor: OwnerPalette.chili,
          inactiveThumbColor: OwnerPalette.inkMuted,
          inactiveTrackColor: OwnerPalette.surfaceStrong,
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class OwnerDropdownField<T> extends StatelessWidget {
  const OwnerDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.labelFor,
    required this.onChanged,
    this.validator,
    this.helperText,
  });

  final String label;
  final T? value;
  final List<T> items;
  final String Function(T value) labelFor;
  final ValueChanged<T?> onChanged;
  final FormFieldValidator<T>? validator;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: spacing.xs),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          validator: validator,
          items: [
            for (final item in items)
              DropdownMenuItem<T>(
                value: item,
                child: Text(
                  labelFor(item),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: onChanged,
          decoration: InputDecoration(
            helperText: helperText,
            helperMaxLines: 3,
            errorMaxLines: 3,
            filled: true,
            fillColor: OwnerPalette.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: OwnerPalette.ink, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

Widget ownerFieldGap(BuildContext context) =>
    SizedBox(height: context.spacing.lg);

String? ownerRequiredValidator(String? value, String label) {
  if (value == null || value.trim().isEmpty) return '$label wajib diisi.';
  return null;
}

String? ownerSlugValidator(String? value) {
  final slug = value?.trim() ?? '';
  if (slug.isEmpty) return 'Slug wajib diisi.';
  if (!isValidOwnerSlug(slug)) {
    return 'Slug hanya huruf kecil, angka, dan tanda hubung.';
  }
  return null;
}

int? parseOwnerInt(String value) {
  final normalized = value.trim().replaceAll('.', '').replaceAll(' ', '');
  if (normalized.isEmpty) return null;
  return int.tryParse(normalized);
}

String? ownerIntValidator(
  String? value, {
  required String label,
  bool required = true,
  int? min,
  int? max,
}) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return required ? '$label wajib diisi.' : null;
  final parsed = parseOwnerInt(text);
  if (parsed == null) return '$label harus berupa angka bulat.';
  if (min != null && parsed < min) return '$label minimal $min.';
  if (max != null && parsed > max) return '$label maksimal $max.';
  return null;
}

Future<bool> showOwnerConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => OwnerThemeScope(
      child: AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(dialogContext).colorScheme.error,
                    foregroundColor: Theme.of(dialogContext)
                        .colorScheme
                        .onError,
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

void showOwnerMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

// Dipakai agar import AppTextField tetap menjadi komponen form canonical di
// halaman owner; alias ini menghindari field mentah tersebar di form.
typedef OwnerTextField = AppTextField;
