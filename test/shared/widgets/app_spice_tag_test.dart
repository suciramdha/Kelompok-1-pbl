import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/shared/widgets/app_spice_tag.dart';

void main() {
  testWidgets('AppSpiceTag menampilkan level pedas', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: Center(child: AppSpiceTag(level: 2))),
      ),
    );

    expect(find.text('Lv 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
