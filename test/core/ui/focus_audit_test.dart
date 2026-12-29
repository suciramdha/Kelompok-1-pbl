import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/cart/presentation/widgets/cart_checkout_bar.dart';
import 'package:lokuak/features/cart/presentation/widgets/cart_phone_card.dart';
import 'package:lokuak/features/home/presentation/widgets/home_search_field.dart';
import 'package:lokuak/features/owner/presentation/widgets/owner_widgets.dart';
import 'package:lokuak/features/profile/presentation/widgets/edit_profile_data_card.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    );
    await tester.pump();
  }

  EditableText editable(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText).first);

  testWidgets('X pencarian Beranda tidak mencuri fokus', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pump(
      tester,
      HomeSearchField(
        controller: controller,
        onChanged: (_) {},
        onClear: controller.clear,
      ),
    );
    await tester.enterText(find.byType(TextField), 'teh');
    await tester.pump();
    expect(
      find.ancestor(
        of: find.byTooltip('Hapus pencarian'),
        matching: find.byType(ExcludeFocus),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(editable(tester).focusNode.hasFocus, isTrue);
    tester.testTextInput.enterText('mie');
    await tester.pump();
    expect(controller.text, 'mie');
  });

  testWidgets('X pencarian owner tidak mencuri fokus', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => OwnerSearchField(
          controller: controller,
          hint: 'Cari menu',
          onChanged: (_) => setState(() {}),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'seblak');
    await tester.pump();
    expect(
      find.ancestor(
        of: find.byTooltip('Hapus pencarian'),
        matching: find.byType(ExcludeFocus),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(editable(tester).focusNode.hasFocus, isTrue);
    tester.testTextInput.enterText('teh');
    await tester.pump();
    expect(controller.text, 'teh');
  });

  testWidgets('Simpan OwnerFormScaffold tidak mencuri fokus field', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: OwnerFormScaffold(
          title: 'Form',
          saving: false,
          onSave: () {},
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(controller: controller),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Kategori');
    await tester.pump();
    expect(
      find.ancestor(
        of: find.text('Simpan'),
        matching: find.byType(ExcludeFocus),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(editable(tester).focusNode.hasFocus, isTrue);
    tester.testTextInput.enterText('Kategori baru');
    await tester.pump();
    expect(controller.text, 'Kategori baru');
  });

  testWidgets('checkout telepon tidak autovalidate agresif dan Pesan Sekarang '
      'tidak mencuri fokus', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pump(
      tester,
      Column(
        children: [
          Form(child: CartPhoneCard(controller: controller)),
          CartCheckoutBar(total: 7000, onCheckout: () {}),
        ],
      ),
    );
    await tester.enterText(find.byType(TextFormField), '08');
    await tester.pump();
    final field = tester.widget<TextFormField>(find.byType(TextFormField));
    expect(field.autovalidateMode, AutovalidateMode.disabled);
    expect(
      find.ancestor(
        of: find.text('Pesan Sekarang'),
        matching: find.byType(ExcludeFocus),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Pesan Sekarang'));
    await tester.pump();
    expect(editable(tester).focusNode.hasFocus, isTrue);
  });

  testWidgets('field profil termasuk email mengikuti autovalidate Form', (
    tester,
  ) async {
    final controllers = List.generate(5, (_) => TextEditingController());
    for (final controller in controllers) {
      addTearDown(controller.dispose);
    }
    await pump(
      tester,
      SingleChildScrollView(
        child: Form(
          child: EditProfileDataCard(
            nameController: controllers[0],
            usernameController: controllers[1],
            phoneController: controllers[2],
            emailController: controllers[3],
            userIdController: controllers[4],
            memberSince: '2026',
          ),
        ),
      ),
    );
    final fields = tester.widgetList<TextFormField>(find.byType(TextFormField));
    expect(fields, hasLength(5));
    for (final field in fields) {
      expect(field.autovalidateMode, AutovalidateMode.disabled);
    }
  });
}
