import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/setup/presentation/supabase_setup_page.dart';

void main() {
  testWidgets('menampilkan perintah run tanpa flag di 320 dp skala 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SupabaseSetupPage(
            missingVariables: ['SUPABASE_URL', 'SUPABASE_ANON_KEY'],
          ),
        ),
      ),
    );

    expect(find.text('flutter run -d <device-id>'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
