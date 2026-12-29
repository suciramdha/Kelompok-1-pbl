import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/auth/presentation/pages/login_page.dart';
import 'package:lokuak/features/auth/presentation/pages/register_page.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: AppTheme.light, home: page),
      ),
    );
    await tester.pump();
  }

  EditableText editableAt(WidgetTester tester, int index) {
    return tester
        .widgetList<EditableText>(find.byType(EditableText))
        .elementAt(index);
  }

  testWidgets(
    'register password pendek: error baru tampil sesudah Daftar, fokus tetap '
    'di field terakhir dan bisa lanjut ketik',
    (tester) async {
      await pumpPage(tester, const RegisterPage());

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Pelanggan Tes');
      await tester.enterText(fields.at(1), 'tes@example.com');
      await tester.enterText(fields.at(2), '123456');
      await tester.tap(find.byTooltip('Lihat kata sandi').first);
      await tester.pump();
      await tester.enterText(fields.at(3), '123456');
      await tester.pump();

      // Sebelum klik Daftar pertama belum ada error, walau password
      // masih pendek.
      expect(find.text('Kata sandi minimal 8 karakter.'), findsNothing);

      // Tombol submit tidak boleh mencuri fokus saat diklik, dan tidak ada
      // refocus programatik sesudah validasi gagal.
      expect(
        find.ancestor(
          of: find.text('Daftar'),
          matching: find.byType(ExcludeFocus),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
      // Fokus tetap di konfirmasi, field terakhir pengguna, bukan dipindah
      // programatik ke password.
      expect(editableAt(tester, 3).focusNode.hasFocus, isTrue);
      expect(editableAt(tester, 2).focusNode.hasFocus, isFalse);
      final selection = editableAt(tester, 3).controller.selection;
      expect(selection.isCollapsed, isTrue);
      expect(
        selection.baseOffset,
        editableAt(tester, 3).controller.text.length,
      );

      // Tanpa mengetuk field lagi, ketikan masuk ke field terakhir.
      tester.testTextInput.enterText('12345678');
      await tester.pump();
      expect(editableAt(tester, 3).controller.text, '12345678');

      // Klik field password lalu ketik juga masuk, dan error hilang.
      await tester.tap(fields.at(2));
      await tester.pump();
      expect(editableAt(tester, 2).focusNode.hasFocus, isTrue);
      tester.testTextInput.enterText('12345678');
      await tester.pump();
      expect(editableAt(tester, 2).controller.text, '12345678');
      expect(find.text('Kata sandi minimal 8 karakter.'), findsNothing);
    },
  );

  testWidgets(
    'login invalid: error baru tampil sesudah Masuk, fokus tetap di field '
    'terakhir dan bisa lanjut ketik',
    (tester) async {
      await pumpPage(tester, const LoginPage());

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'bukan-email');
      await tester.pump();
      // Password sengaja kosong juga; sebelum klik Masuk pertama belum
      // ada error.
      expect(find.text('Format email tidak valid.'), findsNothing);
      expect(find.text('Kata sandi wajib diisi.'), findsNothing);

      expect(
        find.ancestor(
          of: find.text('Masuk'),
          matching: find.byType(ExcludeFocus),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Format email tidak valid.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
      // Fokus tetap di email, field terakhir pengguna.
      expect(editableAt(tester, 0).focusNode.hasFocus, isTrue);
      expect(editableAt(tester, 1).focusNode.hasFocus, isFalse);
      final selection = editableAt(tester, 0).controller.selection;
      expect(selection.isCollapsed, isTrue);
      expect(
        selection.baseOffset,
        editableAt(tester, 0).controller.text.length,
      );

      tester.testTextInput.enterText('bukan-emailx');
      await tester.pump();
      expect(editableAt(tester, 0).controller.text, 'bukan-emailx');
    },
  );

  testWidgets('register ketik satu huruf nama belum ada error; klik Daftar '
      'menampilkan semua error lalu perbaikan live', (tester) async {
    await pumpPage(tester, const RegisterPage());

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'a');
    await tester.pump();

    // Satu huruf di nama tidak boleh memunculkan error apa pun.
    expect(find.text('Nama minimal 3 karakter.'), findsNothing);
    expect(find.text('Email wajib diisi.'), findsNothing);
    expect(find.text('Kata sandi minimal 8 karakter.'), findsNothing);
    expect(find.text('Konfirmasi kata sandi wajib diisi.'), findsNothing);

    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    // Sesudah klik Daftar pertama semua error relevan tampil.
    expect(find.text('Nama minimal 3 karakter.'), findsOneWidget);
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
    expect(find.text('Konfirmasi kata sandi wajib diisi.'), findsOneWidget);

    // Fokus tetap di nama, field terakhir pengguna, ketikan masuk dan
    // error nama hilang saat valid; error lain tetap tampil.
    expect(editableAt(tester, 0).focusNode.hasFocus, isTrue);
    tester.testTextInput.enterText('Abc');
    await tester.pump();
    expect(editableAt(tester, 0).controller.text, 'Abc');
    expect(find.text('Nama minimal 3 karakter.'), findsNothing);
    expect(find.text('Email wajib diisi.'), findsOneWidget);

    // Klik field lain lalu ketik juga masuk dan errornya hilang.
    await tester.tap(fields.at(1));
    await tester.pump();
    expect(editableAt(tester, 1).focusNode.hasFocus, isTrue);
    tester.testTextInput.enterText('tes@example.com');
    await tester.pump();
    expect(editableAt(tester, 1).controller.text, 'tes@example.com');
    expect(find.text('Email wajib diisi.'), findsNothing);
    expect(find.text('Format email tidak valid.'), findsNothing);
  });
}
