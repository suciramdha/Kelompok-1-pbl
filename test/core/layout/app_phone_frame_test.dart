import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/layout/app_phone_frame.dart';

void main() {
  testWidgets('frame web membatasi lebar dan menengahkan aplikasi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const AppPhoneFrame(
          enabled: true,
          child: SizedBox.expand(key: Key('phone-content')),
        ),
      ),
    );

    final content = find.byKey(const Key('phone-content'));
    expect(tester.getSize(content), const Size(480, 800));
    expect(tester.getCenter(content), const Offset(600, 400));
  });

  testWidgets('frame nonaktif tidak mengubah lebar aplikasi', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const AppPhoneFrame(
          enabled: false,
          child: SizedBox.expand(key: Key('phone-content')),
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(const Key('phone-content'))),
      const Size(1200, 800),
    );
  });
}
