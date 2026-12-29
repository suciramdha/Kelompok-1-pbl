import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/auth/presentation/widgets/auth_form_widgets.dart';

void main() {
  testWidgets('toggle mata mengembalikan fokus dan bisa lanjut mengetik', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: AuthPasswordField(
              controller: controller,
              focusNode: focusNode,
              label: 'Kata Sandi',
            ),
          ),
        ),
      ),
    );

    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.keyboardType, TextInputType.visiblePassword);
    // Tanpa autofillHints password: hint itu memutus input web sesudah
    // validasi. Trade-off password manager dicatat di AuthPasswordField.
    expect(editable.autofillHints, isNull);

    await tester.enterText(find.byType(TextFormField), '123456');
    expect(controller.text, '123456');
    expect(focusNode.hasFocus, isTrue);

    // Buka mata: kata sandi terlihat, fokus kembali ke field.
    await tester.tap(find.byTooltip('Lihat kata sandi'));
    await tester.pump();
    expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);
    expect(focusNode.hasFocus, isTrue);
    expect(controller.selection.baseOffset, controller.text.length);

    // Karakter berikutnya harus masuk tanpa mengetuk field lagi.
    await tester.enterText(find.byType(TextFormField), '12345678');
    expect(controller.text, '12345678');

    // Tutup mata lagi: tetap bisa mengetik.
    await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
    await tester.pump();
    expect(find.byTooltip('Lihat kata sandi'), findsOneWidget);
    expect(focusNode.hasFocus, isTrue);

    await tester.enterText(find.byType(TextFormField), '123456789');
    expect(controller.text, '123456789');
  });
}
