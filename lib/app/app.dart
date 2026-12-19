import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/layout/app_phone_frame.dart';
import '../core/supabase/supabase_client.dart';
import '../features/setup/presentation/supabase_setup_page.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class LokuakApp extends ConsumerWidget {
  const LokuakApp({super.key, this.setupFailure});

  /// Diisi saat `initializeSupabase()` gagal karena konfigurasi kosong.
  final SupabaseConfigurationException? setupFailure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failure = setupFailure;
    if (failure != null) {
      return MaterialApp(
        title: 'Seblak Lokuak',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        themeMode: ThemeMode.light,
        builder: (context, child) =>
            AppPhoneFrame(child: child ?? const SizedBox.shrink()),
        home: SupabaseSetupPage(missingVariables: failure.missingVariables),
      );
    }

    return MaterialApp.router(
      title: 'Seblak Lokuak',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      builder: (context, child) =>
          AppPhoneFrame(child: child ?? const SizedBox.shrink()),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
