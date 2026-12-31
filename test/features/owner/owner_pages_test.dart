import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokuak/app/router/app_routes.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/app/theme/app_radius.dart';
import 'package:lokuak/app/theme/app_status_colors.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/ui/app_text_field.dart';
import 'package:lokuak/features/address/presentation/widgets/address_picker_sheet.dart';
import 'package:lokuak/features/address/presentation/widgets/address_search_sheet.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/catalog/domain/entities/catalog_category.dart';
import 'package:lokuak/features/catalog/domain/entities/catalog_menu.dart';
import 'package:lokuak/features/catalog/domain/entities/catalog_menu_summary.dart';
import 'package:lokuak/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:lokuak/features/home/presentation/models/home_catalog.dart';
import 'package:lokuak/features/kasir/presentation/models/kasir_dashboard_data.dart';
import 'package:lokuak/features/kasir/presentation/pages/kasir_order_detail_page.dart';
import 'package:lokuak/features/kasir/presentation/providers/kasir_providers.dart';
import 'package:lokuak/features/kasir/presentation/widgets/kasir_bottom_nav.dart';
import 'package:lokuak/features/kasir/presentation/widgets/owner_return_banner.dart';
import 'package:lokuak/features/orders/domain/entities/placed_order.dart';
import 'package:lokuak/features/owner/domain/entities/owner_models.dart';
import 'package:lokuak/features/owner/presentation/models/owner_stats.dart';
import 'package:lokuak/features/owner/presentation/pages/owner_category_pages.dart';
import 'package:lokuak/features/owner/presentation/pages/owner_menu_pages.dart';
import 'package:lokuak/features/owner/presentation/pages/owner_option_pages.dart';
import 'package:lokuak/features/owner/presentation/pages/owner_outlet_page.dart';
import 'package:lokuak/features/owner/presentation/pages/owner_reports_page.dart';
import 'package:lokuak/features/owner/presentation/pages/owner_summary_page.dart';
import 'package:lokuak/features/owner/presentation/models/owner_report_csv.dart';
import 'package:lokuak/features/owner/presentation/providers/owner_providers.dart';
import 'package:lokuak/features/owner/presentation/services/owner_report_exporter.dart';
import 'package:lokuak/features/owner/presentation/widgets/owner_widgets.dart';

import '../../helpers/fake_owner_repository.dart';
import '../../helpers/test_fonts.dart';

Future<GoRouter> _pumpOwner(
  WidgetTester tester,
  FakeOwnerRepository repository, {
  String initialLocation = AppRoutes.owner,
  List<PlacedOrder>? orders,
  UserRole role = UserRole.owner,
  Size size = const Size(390, 2600),
  double textScale = 1,
  OwnerMenuImagePicker? imagePicker,
  OwnerReportCsvExporter? csvExporter,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  if (textScale != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  final effectiveOrders = orders ?? fakeOwnerOrders();
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.owner,
        builder: (context, state) => const OwnerSummaryPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerMenuNew,
        builder: (context, state) => const OwnerMenuFormPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerMenuEdit,
        builder: (context, state) =>
            OwnerMenuFormPage(menuId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.ownerMenu,
        builder: (context, state) =>
            OwnerMenuPage(initialStatus: state.uri.queryParameters['status']),
      ),
      GoRoute(
        path: AppRoutes.ownerCategoryNew,
        builder: (context, state) => const OwnerCategoryFormPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerCategoryEdit,
        builder: (context, state) =>
            OwnerCategoryFormPage(categoryId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.ownerCategories,
        builder: (context, state) => const OwnerCategoriesPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerOptionGroupNew,
        builder: (context, state) => const OwnerOptionGroupFormPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerOptionGroupEdit,
        builder: (context, state) =>
            OwnerOptionGroupFormPage(groupId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.ownerOptionNew,
        builder: (context, state) => const OwnerOptionFormPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerOptionEdit,
        builder: (context, state) =>
            OwnerOptionFormPage(optionId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.ownerOptions,
        builder: (context, state) => const OwnerOptionsPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerReportDetail,
        builder: (context, state) =>
            OwnerReportDetailPage(orderId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.ownerReports,
        builder: (context, state) => const OwnerReportsPage(),
      ),
      GoRoute(
        path: AppRoutes.ownerOutlet,
        builder: (context, state) => const OwnerOutletPage(),
      ),
      GoRoute(
        path: AppRoutes.kasir,
        builder: (context, state) => const Scaffold(
          body: Column(
            children: [OwnerReturnBanner(), Text('Dashboard Kasir')],
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ownerRepositoryProvider.overrideWithValue(repository),
        if (imagePicker != null)
          ownerMenuImagePickerProvider.overrideWithValue(imagePicker),
        if (csvExporter != null)
          ownerReportCsvExporterProvider.overrideWithValue(csvExporter),
        ownerOrdersProvider.overrideWith(
          (ref) => Stream.value(effectiveOrders),
        ),
        kasirDashboardProvider.overrideWith(
          (ref) => Stream.value(KasirDashboardData.fromOrders(effectiveOrders)),
        ),
        sessionProvider.overrideWithValue(
          AuthSession(id: 'owner-1', email: 'owner@lokuak.dev', role: role),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

/// Rect border yang benar-benar dicat [InputDecorator].
///
/// Tinggi widget [TextField]/[TextFormField] dapat lebih besar daripada
/// bordernya karena `minHeight` dan helper/error ikut dihitung di kotak
/// layout. `_BorderContainer` adalah render object privat Flutter yang
/// ukurannya persis container border, jadi test geometri memakai rect ini.
Rect _inputBorderRect(WidgetTester tester, Finder finder) {
  Rect? borderRect;

  void visit(Element element) {
    if (borderRect == null &&
        element.widget.runtimeType.toString() == '_BorderContainer') {
      final renderObject = element.renderObject;
      if (renderObject is RenderBox && renderObject.hasSize) {
        borderRect =
            renderObject.localToGlobal(Offset.zero) & renderObject.size;
      }
    }
    element.visitChildren(visit);
  }

  visit(tester.element(finder));
  expect(borderRect, isNotNull, reason: 'border InputDecorator tidak ada');
  return borderRect!;
}

void _expectOwnerChipContrast(
  WidgetTester tester,
  String label, {
  required bool selected,
}) {
  final chip = find.widgetWithText(OwnerChoiceChip, label);
  expect(chip, findsOneWidget, reason: label);
  final material = tester.widget<Material>(
    find.descendant(of: chip, matching: find.byType(Material)).first,
  );
  final text = tester.widget<Text>(
    find.descendant(of: chip, matching: find.byType(Text)).first,
  );
  expect(
    material.color,
    selected ? OwnerPalette.ink : OwnerPalette.surface,
    reason: 'latar chip $label',
  );
  expect(
    text.style?.color,
    selected ? Colors.white : OwnerPalette.ink,
    reason: 'teks chip $label',
  );
  expect(
    material.color,
    isNot(text.style?.color),
    reason: 'chip $label tidak boleh putih di putih',
  );
  expect(
    tester.getSize(chip).height,
    greaterThanOrEqualTo(48),
    reason: 'target sentuh chip $label',
  );
  final semantics = tester.widget<Semantics>(
    find.descendant(of: chip, matching: find.byType(Semantics)).first,
  );
  expect(semantics.container, isTrue);
  expect(semantics.properties.button, isTrue);
  expect(semantics.properties.selected, selected);
  expect(semantics.properties.label, label);
  expect(semantics.properties.onTap, isNotNull);
}

void _expectDrawerItemContrast(
  WidgetTester tester,
  String label, {
  required bool selected,
}) {
  final inkWellFinder = find
      .ancestor(of: find.text(label).last, matching: find.byType(InkWell))
      .first;
  expect(inkWellFinder, findsOneWidget, reason: label);
  final inkWell = tester.widget<InkWell>(inkWellFinder);
  final material = tester.widget<Material>(
    find.ancestor(of: inkWellFinder, matching: find.byType(Material)).first,
  );
  final text = tester.widget<Text>(
    find.descendant(of: inkWellFinder, matching: find.byType(Text)).first,
  );
  final icon = tester.widget<Icon>(
    find.descendant(of: inkWellFinder, matching: find.byType(Icon)).first,
  );

  if (selected) {
    expect(material.color, Colors.white, reason: 'latar aktif $label');
    expect(text.style?.color, OwnerPalette.chiliDark);
    expect(icon.color, OwnerPalette.chiliDark);
    expect(inkWell.hoverColor, OwnerPalette.menuSelected);
    expect(inkWell.focusColor, OwnerPalette.chiliSoft);
    expect(inkWell.highlightColor, OwnerPalette.chili.withValues(alpha: 0.14));
    expect(inkWell.splashColor, OwnerPalette.chili.withValues(alpha: 0.18));
  } else {
    expect(material.color, Colors.transparent, reason: 'latar $label');
    expect(text.style?.color, Colors.white, reason: 'teks $label');
    expect(icon.color, Colors.white, reason: 'ikon $label');
    expect(inkWell.hoverColor, OwnerPalette.drawerHover);
    expect(inkWell.focusColor, OwnerPalette.drawerFocus);
    expect(inkWell.highlightColor, OwnerPalette.drawerPressed);
    expect(inkWell.splashColor, Colors.white.withValues(alpha: 0.14));
    // Regresi screenshot: hover/focus drawer gelap tidak boleh kembali ke
    // permukaan terang tema owner yang membuat ikon/teks putih hilang.
    expect(inkWell.hoverColor, isNot(OwnerPalette.surfaceMuted));
    expect(inkWell.focusColor, isNot(OwnerPalette.focusSurface));
  }
}

Offset _labelTopLeft(WidgetTester tester, String label) {
  final finder = find.text(label);
  expect(finder, findsOneWidget, reason: label);
  return tester.getTopLeft(finder);
}

void _expectSameRow(WidgetTester tester, String first, String second) {
  final firstPosition = _labelTopLeft(tester, first);
  final secondPosition = _labelTopLeft(tester, second);
  expect(
    (firstPosition.dy - secondPosition.dy).abs(),
    lessThanOrEqualTo(0.5),
    reason: '$first dan $second harus sejajar satu baris',
  );
  expect(
    secondPosition.dx,
    greaterThan(firstPosition.dx),
    reason: '$second harus berada di kolom kanan $first',
  );
}

void _expectStacked(WidgetTester tester, String first, String second) {
  final firstPosition = _labelTopLeft(tester, first);
  final secondPosition = _labelTopLeft(tester, second);
  expect(
    (firstPosition.dx - secondPosition.dx).abs(),
    lessThanOrEqualTo(0.5),
    reason: '$first dan $second harus kembali satu kolom',
  );
  expect(
    secondPosition.dy,
    greaterThan(firstPosition.dy),
    reason: '$second harus berada di bawah $first',
  );
}

void main() {
  setUpAll(loadAppFonts);

  test('slug server ditiru fake dan nama katalog divalidasi', () {
    expect(
      generatedOwnerSlugBase('Paket Hemat 2 Orang!', fallback: 'menu'),
      'paket-hemat-2-orang',
    );
    expect(
      generatedOwnerSlugBase('Café Crème Brûlée', fallback: 'menu'),
      'cafe-creme-brulee',
    );
    expect(generatedOwnerSlugBase('🍜🍜', fallback: 'opsi'), 'opsi');
    expect(hasOwnerCatalogNameContent('Seblak 2'), isTrue);
    expect(hasOwnerCatalogNameContent('🍜 !!!'), isFalse);
    expect(
      ownerCatalogNameValidator('🍜', 'Nama menu'),
      'Nama menu harus mengandung huruf atau angka.',
    );
  });

  test('fake owner membuat slug unik dan rename tidak mengubahnya', () async {
    final repository = FakeOwnerRepository();

    final firstCategoryId = await repository.saveCategory(
      const OwnerCategoryInput(name: 'Paket Hemat', isActive: true),
    );
    final secondCategoryId = await repository.saveCategory(
      const OwnerCategoryInput(name: 'Paket Hemat', isActive: true),
    );
    expect(
      repository.snapshot.categoryById(firstCategoryId)?.slug,
      'paket-hemat-2',
    );
    expect(
      repository.snapshot.categoryById(secondCategoryId)?.slug,
      'paket-hemat-3',
    );
    // Kategori existing maksimum 30: dua kategori baru masuk bawah berurutan.
    expect(repository.snapshot.categoryById(firstCategoryId)?.sortOrder, 40);
    expect(repository.snapshot.categoryById(secondCategoryId)?.sortOrder, 50);

    await repository.saveCategory(
      OwnerCategoryInput(
        id: firstCategoryId,
        name: 'Paket Keluarga',
        isActive: true,
      ),
    );
    expect(
      repository.snapshot.categoryById(firstCategoryId)?.slug,
      'paket-hemat-2',
    );
    // Edit mempertahankan urutan existing persis.
    expect(repository.snapshot.categoryById(firstCategoryId)?.sortOrder, 40);

    final groupId = await repository.saveOptionGroup(
      const OwnerOptionGroupInput(
        name: 'Topping Frozen',
        type: 'multi',
        isRequired: false,
        minSelect: 0,
      ),
    );
    expect(repository.snapshot.groupById(groupId)?.slug, 'grup-topping-frozen');
    // Grup existing maksimum 20: grup baru masuk paling bawah.
    expect(repository.snapshot.groupById(groupId)?.sortOrder, 30);

    final optionId = await repository.saveOption(
      OwnerOptionInput(
        groupId: groupId,
        name: 'Level 9',
        description: '',
        priceDelta: 0,
        isRecommended: false,
        maxQty: 1,
        isActive: true,
      ),
    );
    expect(
      repository.snapshot.options
          .singleWhere((option) => option.id == optionId)
          .slug,
      'level-9-2',
    );
    // Scope opsi per grup: grup baru masih kosong, jadi mulai 10 walau
    // grup lain sudah punya opsi berurutan 20.
    expect(
      repository.snapshot.options
          .singleWhere((option) => option.id == optionId)
          .sortOrder,
      10,
    );

    final toppingOptionId = await repository.saveOption(
      const OwnerOptionInput(
        groupId: 'group-topping',
        name: 'Sosis',
        description: '',
        priceDelta: 3000,
        isRecommended: false,
        maxQty: 2,
        isActive: true,
      ),
    );
    expect(
      repository.snapshot.options
          .singleWhere((option) => option.id == toppingOptionId)
          .sortOrder,
      30,
      reason: 'opsi baru masuk bawah grup topping (maksimum existing 20)',
    );
    await repository.saveOption(
      OwnerOptionInput(
        id: toppingOptionId,
        groupId: 'group-topping',
        name: 'Sosis Bakar',
        description: '',
        priceDelta: 3500,
        isRecommended: true,
        maxQty: 2,
        isActive: true,
      ),
    );
    expect(
      repository.snapshot.options
          .singleWhere((option) => option.id == toppingOptionId)
          .sortOrder,
      30,
      reason: 'edit opsi mempertahankan urutan existing',
    );

    await repository.saveOptionGroup(
      OwnerOptionGroupInput(
        id: groupId,
        name: 'Topping Frozen Premium',
        type: 'multi',
        isRequired: false,
        minSelect: 0,
      ),
    );
    expect(repository.snapshot.groupById(groupId)?.sortOrder, 30);

    final newMenuId = await repository.saveMenu(
      const OwnerMenuInput(
        name: 'Seblak Baru',
        description: '',
        categoryId: 'cat-seblak',
        basePrice: 16000,
        isAvailable: true,
        isFeatured: false,
      ),
      groupIds: const {},
      optionIds: const {},
    );
    expect(
      repository.snapshot.menuById(newMenuId)?.sortOrder,
      30,
      reason: 'menu baru masuk bawah kategorinya (maksimum existing 20)',
    );
    await repository.saveMenu(
      OwnerMenuInput(
        id: newMenuId,
        name: 'Seblak Baru Premium',
        description: '',
        categoryId: 'cat-seblak',
        basePrice: 18000,
        isAvailable: true,
        isFeatured: false,
      ),
      groupIds: const {},
      optionIds: const {},
    );
    expect(
      repository.snapshot.menuById(newMenuId)?.sortOrder,
      30,
      reason: 'edit kategori sama mempertahankan urutan',
    );
    await repository.saveMenu(
      OwnerMenuInput(
        id: newMenuId,
        name: 'Seblak Baru Premium',
        description: '',
        categoryId: 'cat-paket',
        basePrice: 18000,
        isAvailable: true,
        isFeatured: false,
      ),
      groupIds: const {},
      optionIds: const {},
    );
    expect(
      repository.snapshot.menuById(newMenuId)?.sortOrder,
      20,
      reason: 'pindah kategori masuk bawah tujuan (maksimum existing 10)',
    );
    await repository.reorderMenus([newMenuId, 'menu-3']);
    expect(repository.snapshot.menuById(newMenuId)?.sortOrder, 10);
    expect(repository.snapshot.menuById('menu-3')?.sortOrder, 20);

    await repository.reorderCategories([
      secondCategoryId,
      firstCategoryId,
      'cat-seblak',
    ]);
    expect(repository.snapshot.categoryById(secondCategoryId)?.sortOrder, 10);
    expect(repository.snapshot.categoryById(firstCategoryId)?.sortOrder, 20);
    expect(repository.snapshot.categoryById('cat-seblak')?.sortOrder, 30);
  });

  testWidgets('empat form katalog owner tanpa input slug', (tester) async {
    for (final route in [
      AppRoutes.ownerCategoryNew,
      AppRoutes.ownerMenuNew,
      AppRoutes.ownerOptionGroupNew,
      AppRoutes.ownerOptionNew,
    ]) {
      await _pumpOwner(
        tester,
        FakeOwnerRepository(),
        initialLocation: route,
        size: const Size(390, 3000),
      );
      expect(find.text('Slug'), findsNothing, reason: route);
      expect(find.textContaining('slug'), findsNothing, reason: route);
      expect(tester.takeException(), isNull, reason: route);
    }
  });

  test('validasi foto menu dari magic bytes dan batas 2 MB', () {
    final jpeg = OwnerMenuImageDraft.validated(
      Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]),
    );
    expect(jpeg.contentType, 'image/jpeg');
    expect(jpeg.extension, 'jpg');

    final png = OwnerMenuImageDraft.validated(
      Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    );
    expect(png.contentType, 'image/png');
    expect(png.extension, 'png');

    final webp = OwnerMenuImageDraft.validated(
      Uint8List.fromList('RIFFxxxxWEBP'.codeUnits),
    );
    expect(webp.contentType, 'image/webp');
    expect(webp.extension, 'webp');

    expect(
      () => OwnerMenuImageDraft.validated(
        Uint8List.fromList('<svg></svg>'.codeUnits),
      ),
      throwsA(isA<OwnerMenuImageValidationException>()),
    );
    final oversized = Uint8List(ownerMenuImageMaxBytes + 1);
    oversized.setAll(0, [0xff, 0xd8, 0xff]);
    expect(
      () => OwnerMenuImageDraft.validated(oversized),
      throwsA(isA<OwnerMenuImageValidationException>()),
    );
  });

  test('path foto menu acak dan hanya URL bucket yang dikenali', () {
    final path = ownerMenuImageStoragePath('jpg');
    expect(isOwnerMenuImageStoragePath(path), isTrue);
    expect(
      ownerMenuImagePathFromUrl(
        'https://project.supabase.co/storage/v1/object/public/'
        '$ownerMenuImageBucket/$path',
      ),
      path,
    );
    expect(
      ownerMenuImagePathFromUrl('https://images.unsplash.com/photo-1'),
      isNull,
    );
    expect(
      ownerMenuImagePathFromUrl(
        'https://project.supabase.co/storage/v1/object/public/'
        'bucket-lain/$path',
      ),
      isNull,
    );
  });

  test('sumber foto web selalu galeri dan error picker jelas', () {
    // Web langsung file picker; kamera tidak diteruskan ke plugin.
    expect(
      resolveOwnerMenuImageSource(OwnerMenuImageSource.camera, isWeb: true),
      OwnerMenuImageSource.gallery,
    );
    expect(
      resolveOwnerMenuImageSource(OwnerMenuImageSource.gallery, isWeb: true),
      OwnerMenuImageSource.gallery,
    );
    // Android mempertahankan pilihan galeri/kamera owner.
    expect(
      resolveOwnerMenuImageSource(OwnerMenuImageSource.camera, isWeb: false),
      OwnerMenuImageSource.camera,
    );
    expect(
      resolveOwnerMenuImageSource(OwnerMenuImageSource.gallery, isWeb: false),
      OwnerMenuImageSource.gallery,
    );

    // Error picker tidak jatuh ke pesan generik.
    expect(
      ownerFailureMessage(
        const OwnerMenuImagePickerException(
          'Pemilih foto belum tersedia di sesi ini. '
          'Muat ulang halaman lalu coba lagi.',
        ),
      ),
      'Pemilih foto belum tersedia di sesi ini. '
      'Muat ulang halaman lalu coba lagi.',
    );
  });

  test('fake owner upload ganti hapus dan kompensasi foto menu', () async {
    OwnerMenuInput input({
      String? id,
      OwnerMenuImageDraft? draft,
      bool removeImage = false,
    }) => OwnerMenuInput(
      id: id,
      name: 'Seblak Foto',
      description: '',
      categoryId: 'cat-seblak',
      basePrice: 15000,
      isAvailable: true,
      isFeatured: false,
      imageDraft: draft,
      removeImage: removeImage,
    );
    final jpeg = OwnerMenuImageDraft.validated(
      Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]),
    );
    final png = OwnerMenuImageDraft.validated(
      Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    );

    final repository = FakeOwnerRepository();
    final menuId = await repository.saveMenu(
      input(draft: jpeg),
      groupIds: const {},
      optionIds: const {},
    );
    final firstPath = repository.uploadedMenuImagePaths.single;
    expect(
      repository.snapshot.menuById(menuId)?.imageUrl,
      contains('/$ownerMenuImageBucket/$firstPath'),
    );
    expect(repository.deletedMenuImagePaths, isEmpty);

    await repository.saveMenu(
      input(id: menuId, draft: png),
      groupIds: const {},
      optionIds: const {},
    );
    expect(repository.uploadedMenuImagePaths, hasLength(2));
    expect(repository.deletedMenuImagePaths, [firstPath]);

    final secondPath = repository.uploadedMenuImagePaths.last;
    await repository.saveMenu(
      input(id: menuId, removeImage: true),
      groupIds: const {},
      optionIds: const {},
    );
    expect(repository.snapshot.menuById(menuId)?.imageUrl, isNull);
    expect(repository.deletedMenuImagePaths, [firstPath, secondPath]);

    // URL eksternal lama dipertahankan saat edit biasa dan tidak dihapus
    // dari Storage saat owner menghapus foto.
    final base = fakeOwnerSnapshot();
    final externalRepository = FakeOwnerRepository(
      snapshot: OwnerSnapshot(
        categories: base.categories,
        menus: [
          const OwnerMenu(
            id: 'menu-1',
            slug: 'seblak-original',
            name: 'Seblak Original',
            description: '',
            categoryId: 'cat-seblak',
            basePrice: 15000,
            imageUrl: 'https://images.unsplash.com/photo-lama',
            isAvailable: true,
            isFeatured: false,
            sortOrder: 10,
          ),
          ...base.menus.skip(1),
        ],
        groups: base.groups,
        options: base.options,
        menuGroupLinks: base.menuGroupLinks,
        menuOptionLinks: base.menuOptionLinks,
        outlet: base.outlet,
      ),
    );
    await externalRepository.saveMenu(
      input(id: 'menu-1'),
      groupIds: const {},
      optionIds: const {},
    );
    expect(
      externalRepository.snapshot.menuById('menu-1')?.imageUrl,
      'https://images.unsplash.com/photo-lama',
    );
    await externalRepository.saveMenu(
      input(id: 'menu-1', removeImage: true),
      groupIds: const {},
      optionIds: const {},
    );
    expect(externalRepository.snapshot.menuById('menu-1')?.imageUrl, isNull);
    expect(externalRepository.deletedMenuImagePaths, isEmpty);

    final failingRepository = FakeOwnerRepository()..failNextSaveMenu = true;
    await expectLater(
      failingRepository.saveMenu(
        input(draft: jpeg),
        groupIds: const {},
        optionIds: const {},
      ),
      throwsA(isA<NetworkFailure>()),
    );
    expect(failingRepository.uploadedMenuImagePaths, hasLength(1));
    expect(
      failingRepository.deletedMenuImagePaths,
      failingRepository.uploadedMenuImagePaths,
    );

    final uploadFailingRepository = FakeOwnerRepository()
      ..failNextMenuImageUpload = true;
    await expectLater(
      uploadFailingRepository.saveMenu(
        input(draft: jpeg),
        groupIds: const {},
        optionIds: const {},
      ),
      throwsA(isA<NetworkFailure>()),
    );
    expect(uploadFailingRepository.uploadedMenuImagePaths, isEmpty);
    expect(uploadFailingRepository.deletedMenuImagePaths, isEmpty);
  });

  testWidgets('form menu pilih foto tanpa field URL manual', (tester) async {
    final repository = FakeOwnerRepository();
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
    );
    OwnerMenuImageSource? pickedSource;
    await _pumpOwner(
      tester,
      repository,
      initialLocation: AppRoutes.ownerMenuNew,
      size: const Size(390, 3000),
      imagePicker: (source) async {
        pickedSource = source;
        return OwnerMenuImageDraft.validated(pngBytes);
      },
    );

    expect(find.text('URL gambar'), findsNothing);
    expect(find.text('Foto menu'), findsOneWidget);
    expect(find.text('Pilih foto'), findsOneWidget);
    await tester.ensureVisible(find.text('Pilih foto'));
    await tester.tap(find.text('Pilih foto'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih dari galeri'), findsOneWidget);
    expect(find.text('Ambil foto'), findsOneWidget);
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();

    expect(pickedSource, OwnerMenuImageSource.gallery);
    expect(find.text('Ganti foto'), findsOneWidget);
    expect(find.text('Hapus foto'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Seblak Foto Baru',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '15000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(repository.savedMenu?.imageDraft?.contentType, 'image/png');
    expect(repository.uploadedMenuImagePaths, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('form kategori menu grup opsi tanpa Urutan tampil', (
    tester,
  ) async {
    for (final route in [
      AppRoutes.ownerCategoryNew,
      AppRoutes.ownerCategoryEditPath('cat-seblak'),
      AppRoutes.ownerMenuNew,
      AppRoutes.ownerMenuEditPath('menu-1'),
      AppRoutes.ownerOptionGroupNew,
      AppRoutes.ownerOptionGroupEditPath('group-pedas'),
      AppRoutes.ownerOptionNew,
      AppRoutes.ownerOptionEditPath('option-telur'),
    ]) {
      await _pumpOwner(
        tester,
        FakeOwnerRepository(),
        initialLocation: route,
        size: const Size(390, 3000),
      );
      expect(find.text('Urutan tampil'), findsNothing, reason: route);
      expect(tester.takeException(), isNull, reason: route);
    }
  });

  test('statistik laporan memisahkan omzet lunas dari pesanan masuk', () {
    final now = DateTime(2026, 12, 26, 12);
    final stats = OwnerReportStats.fromOrders(
      fakeOwnerOrders(now: now),
      period: OwnerReportPeriod.today,
      now: now,
    );
    expect(stats.createdCount, 2);
    expect(stats.paidCount, 1);
    expect(stats.omzetLunas, 32000);
    expect(stats.unpaidCount, 1);
    expect(stats.bestSellers.first.name, 'Seblak Original');
    expect(stats.bestSellers.first.quantity, 2);

    final yesterday = OwnerReportStats.fromOrders(
      fakeOwnerOrders(now: now),
      period: OwnerReportPeriod.yesterday,
      now: now,
    );
    expect(yesterday.createdCount, 1);
    expect(yesterday.cancelledCount, 1);
    expect(yesterday.waitingConfirmationCount, 1);
  });

  test('Beranda menerima kategori baru dan seblak non-unggulan', () {
    CatalogMenuSummary menu(
      String id,
      String slug,
      String categoryId, {
      bool featured = false,
    }) {
      return CatalogMenuSummary(
        menu: CatalogMenu(
          id: id,
          slug: slug,
          name: slug,
          description: '',
          categoryId: categoryId,
          basePrice: 10000,
          isAvailable: true,
          isFeatured: featured,
          sortOrder: 10,
        ),
        spiceLevels: const [],
        isCustomizable: false,
      );
    }

    final seblakFeatured = menu('m1', 'seblak-unggulan', 'c1', featured: true);
    final seblakPlain = menu('m2', 'seblak-biasa', 'c1');
    final paket = menu('m3', 'paket-baru', 'c2');
    final catalog = HomeCatalog.fromSnapshot(
      CatalogSnapshot(
        categories: const [
          CatalogCategory(
            id: 'c2',
            slug: 'paket-hemat',
            name: 'Paket Hemat',
            sortOrder: 20,
          ),
          CatalogCategory(
            id: 'c1',
            slug: 'seblak',
            name: 'Seblak',
            sortOrder: 10,
          ),
          CatalogCategory(
            id: 'c3',
            slug: 'kosong',
            name: 'Kosong',
            sortOrder: 30,
          ),
        ],
        menusByCategoryId: {
          'c1': [seblakFeatured, seblakPlain],
          'c2': [paket],
        },
        menus: [seblakFeatured, seblakPlain, paket],
        featured: seblakFeatured,
      ),
    );

    expect(catalog.categories.map((c) => c.slug), [
      'all',
      'seblak',
      'paket-hemat',
    ]);
    expect(
      catalog.dishesByCategory.values.expand((d) => d).map((d) => d.id),
      containsAll(['seblak-unggulan', 'seblak-biasa', 'paket-baru']),
    );
  });

  testWidgets('shell owner memakai drawer tanpa bottom bar', (tester) async {
    await _pumpOwner(tester, FakeOwnerRepository());

    expect(find.text('Ringkasan'), findsWidgets);
    expect(find.byType(KasirBottomNav), findsNothing);
    expect(find.byTooltip('Buka menu owner'), findsOneWidget);

    await tester.tap(find.byTooltip('Buka menu owner'));
    await tester.pumpAndSettle();

    for (final label in [
      'OPERASIONAL',
      'Mode Kasir',
      'KATALOG',
      'Menu',
      'Kategori',
      'Opsi & Topping',
      'BISNIS',
      'Laporan Penjualan',
      'Pengaturan Outlet',
      'AKUN',
      'Keluar',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.text('Owner'), findsWidgets);
  });

  testWidgets('hover drawer owner tetap kontras dan navigasi bekerja', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOutlet,
    );

    await tester.tap(find.byTooltip('Buka menu owner'));
    await tester.pumpAndSettle();

    _expectDrawerItemContrast(tester, 'Kategori', selected: false);
    _expectDrawerItemContrast(tester, 'Mode Kasir', selected: false);
    _expectDrawerItemContrast(tester, 'Keluar', selected: false);
    _expectDrawerItemContrast(tester, 'Pengaturan Outlet', selected: true);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Kategori').last));
    await tester.pump();
    _expectDrawerItemContrast(tester, 'Kategori', selected: false);
    expect(tester.takeException(), isNull);

    await mouse.moveTo(tester.getCenter(find.text('Pengaturan Outlet').last));
    await tester.pump();
    _expectDrawerItemContrast(tester, 'Pengaturan Outlet', selected: true);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Kategori').last);
    await tester.pumpAndSettle();
    expect(find.text('Tambah Kategori'), findsOneWidget);
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('ringkasan owner menampilkan omzet dan aksi cepat', (
    tester,
  ) async {
    await _pumpOwner(tester, FakeOwnerRepository());

    expect(find.textContaining('Omzet lunas hari ini'), findsOneWidget);
    expect(find.text('Tambah Menu'), findsOneWidget);
    expect(find.text('Lihat Menu Habis'), findsOneWidget);
    expect(find.text('Mode Kasir'), findsWidgets);
    expect(find.text('Menu terlaris hari ini'), findsOneWidget);
  });

  testWidgets('menu owner bisa filter habis dan tandai tersedia', (
    tester,
  ) async {
    final repository = FakeOwnerRepository();
    await _pumpOwner(
      tester,
      repository,
      initialLocation: AppRoutes.ownerMenuSoldOutPath(),
    );

    expect(find.text('Seblak Telur'), findsOneWidget);
    expect(find.text('Seblak Original'), findsNothing);

    await tester.tap(find.byTooltip('Aksi Seblak Telur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai tersedia'));
    await tester.pumpAndSettle();

    expect(repository.actions, contains('setMenuAvailable:menu-2:true'));
  });

  testWidgets('form menu menolak harga coret tidak masuk akal', (tester) async {
    final repository = FakeOwnerRepository();
    await _pumpOwner(
      tester,
      repository,
      initialLocation: AppRoutes.ownerMenuNew,
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Menu Uji');
    await tester.enterText(find.byType(TextFormField).at(2), '10000');
    await tester.enterText(find.byType(TextFormField).at(3), '9000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Harga coret harus lebih besar dari harga dasar.'),
      findsOneWidget,
    );
    expect(repository.savedMenu, isNull);
  });

  testWidgets('kategori owner tampil dengan jumlah menu dan status', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerCategories,
    );

    expect(find.text('Paket Hemat'), findsOneWidget);
    expect(find.text('1 menu'), findsWidgets);
    expect(find.textContaining('urutan'), findsNothing);
    expect(find.text('Nonaktif'), findsWidgets);
    expect(find.text('Tambah Kategori'), findsOneWidget);
  });

  testWidgets('opsi owner menampilkan grup, opsi aktif, dan nonaktif', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptions,
    );

    expect(find.text('Grup Opsi'), findsOneWidget);
    expect(find.text('Daftar Opsi'), findsOneWidget);
    expect(find.text('Level Pedas'), findsWidgets);
    expect(find.text('Telur'), findsOneWidget);
    expect(find.text('Keju'), findsOneWidget);
    expect(find.text('Nonaktif'), findsWidgets);
    expect(find.textContaining('Urutan '), findsNothing);
    expect(find.textContaining('urutan '), findsNothing);
    expect(find.textContaining('/level-pedas'), findsNothing);
    expect(find.textContaining(r'${group.slug}'), findsNothing);
  });

  for (final width in [320.0, 360.0, 390.0, 480.0]) {
    testWidgets(
      'kartu opsi nama panjang padat tanpa overflow di ${width.toInt()}dp',
      (tester) async {
        final base = fakeOwnerSnapshot();
        const longName = 'Dumpling Keju Lumer Isi Ayam Pedas';
        final repository = FakeOwnerRepository(
          snapshot: OwnerSnapshot(
            categories: base.categories,
            menus: base.menus,
            groups: base.groups,
            options: const [
              OwnerOption(
                id: 'option-long',
                groupId: 'group-topping',
                slug: 'dumpling-keju-lumer-isi-ayam-pedas',
                name: longName,
                description: '',
                priceDelta: 3500,
                isRecommended: true,
                maxQty: 3,
                sortOrder: 10,
                isActive: true,
                tag: 'Favorit',
              ),
            ],
            menuGroupLinks: base.menuGroupLinks,
            menuOptionLinks: base.menuOptionLinks,
            outlet: base.outlet,
          ),
        );

        await _pumpOwner(
          tester,
          repository,
          initialLocation: AppRoutes.ownerOptions,
          size: Size(width, 2600),
          textScale: width == 320 ? 1.6 : 1,
        );

        expect(tester.takeException(), isNull);
        expect(find.text(longName), findsOneWidget);
        expect(find.textContaining('+Rp'), findsOneWidget);
        expect(find.byType(Switch), findsOneWidget);
        expect(find.text('Aktif'), findsWidgets);
        expect(find.text('Rekomendasi'), findsOneWidget);
        expect(find.textContaining('Favorit'), findsOneWidget);

        final card = find.ancestor(
          of: find.text(longName),
          matching: find.byType(OwnerCard),
        );
        expect(card, findsOneWidget);
        if (width == 390) {
          expect(tester.getSize(card).height, lessThanOrEqualTo(168));
        }
      },
    );
  }

  testWidgets('pencarian opsi menampilkan grup konteks tanpa empty state', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptions,
    );

    await tester.enterText(find.byType(TextField).first, 'Keju');
    await tester.pumpAndSettle();

    // Satu di kolom pencarian, satu baris opsi hasil pencarian.
    expect(find.text('Keju'), findsNWidgets(2));
    expect(find.text('Topping'), findsWidgets);
    expect(find.text('Level Pedas'), findsNothing);
    expect(find.text('Tidak ada grup yang cocok'), findsNothing);
    expect(find.text('Tidak ada opsi yang cocok'), findsNothing);
  });

  testWidgets('filter opsi nonaktif hanya menampilkan grup terkait', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptions,
    );

    await tester.tap(find.widgetWithText(OwnerChoiceChip, 'Opsi nonaktif'));
    await tester.pumpAndSettle();

    expect(
      find.text('Grup yang tampil adalah grup yang memiliki opsi nonaktif.'),
      findsOneWidget,
    );
    expect(find.text('Keju'), findsOneWidget);
    expect(find.text('Telur'), findsNothing);
    expect(find.text('Topping'), findsWidgets);
    expect(find.text('Level Pedas'), findsNothing);
  });

  testWidgets('form grup menolak maksimum lebih kecil dari minimum', (
    tester,
  ) async {
    final repository = FakeOwnerRepository();
    await _pumpOwner(
      tester,
      repository,
      initialLocation: AppRoutes.ownerOptionGroupNew,
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Grup Uji');
    await tester.enterText(find.byType(TextFormField).at(1), '3');
    await tester.enterText(find.byType(TextFormField).at(2), '2');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Maksimum tidak boleh lebih kecil dari minimum.'),
      findsOneWidget,
    );
    expect(repository.savedGroup, isNull);
  });

  testWidgets('laporan owner menampilkan rincian dan transaksi', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerReports,
    );

    expect(find.textContaining('Omzet lunas'), findsWidgets);
    expect(find.text('Rincian penjualan lunas'), findsOneWidget);
    expect(find.text('SLK-001'), findsOneWidget);
    expect(find.text('Transaksi'), findsOneWidget);
    expect(find.text('Export CSV \u00b7 2 transaksi'), findsOneWidget);
    expect(
      find.text('Mengikuti periode dan filter yang dipilih.'),
      findsOneWidget,
    );
  });

  testWidgets('klik Export CSV menyerahkan file laporan ke exporter', (
    tester,
  ) async {
    OwnerReportCsv? exported;
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerReports,
      csvExporter: (csv) async {
        exported = csv;
        return OwnerReportCsvExportResult.downloaded;
      },
    );

    await tester.ensureVisible(find.text('Export CSV \u00b7 2 transaksi'));
    await tester.tap(find.text('Export CSV \u00b7 2 transaksi'));
    await tester.pumpAndSettle();

    expect(exported, isNotNull);
    expect(exported!.fileName, startsWith('laporan-lokuak-'));
    expect(exported!.fileName, endsWith('.csv'));
    expect(utf8.decode(exported!.bytes), contains('SLK-001'));
    expect(find.text('CSV terunduh.'), findsOneWidget);
    expect(find.text('Export CSV \u00b7 2 transaksi'), findsOneWidget);
  });

  testWidgets('export CSV nonaktif dan jelas saat transaksi kosong', (
    tester,
  ) async {
    var exportCalls = 0;
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerReports,
      orders: const [],
      csvExporter: (csv) async {
        exportCalls++;
        return OwnerReportCsvExportResult.downloaded;
      },
    );

    final button = find.widgetWithText(FilledButton, 'Export CSV');
    await tester.ensureVisible(button);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(
      find.textContaining('Tidak ada transaksi pada periode ini.'),
      findsOneWidget,
    );
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(exportCalls, 0);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('export CSV Android tidak mengklaim file terunduh', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerReports,
      csvExporter: (csv) async => OwnerReportCsvExportResult.shared,
    );

    final label = find.text('Export CSV \u00b7 2 transaksi');
    await tester.ensureVisible(label);
    await tester.tap(label);
    await tester.pumpAndSettle();

    expect(find.text('CSV berhasil dibagikan.'), findsOneWidget);
    expect(find.text('CSV terunduh.'), findsNothing);
  });

  testWidgets('chip terpilih owner kontras sejak frame pertama', (
    tester,
  ) async {
    for (final width in [320.0, 390.0, 480.0]) {
      await _pumpOwner(
        tester,
        FakeOwnerRepository(),
        initialLocation: AppRoutes.ownerReports,
        size: Size(width, 3000),
      );
      _expectOwnerChipContrast(tester, 'Hari ini', selected: true);
      _expectOwnerChipContrast(tester, '30 hari', selected: false);

      await tester.tap(find.widgetWithText(OwnerChoiceChip, '30 hari'));
      // Satu frame saja, tanpa menunggu animasi: latar dan teks harus
      // sudah berubah bersamaan, tidak putih di putih.
      await tester.pump();
      _expectOwnerChipContrast(tester, '30 hari', selected: true);
      _expectOwnerChipContrast(tester, 'Hari ini', selected: false);

      await tester.pumpAndSettle();
      _expectOwnerChipContrast(tester, '30 hari', selected: true);
      expect(find.textContaining('Omzet lunas'), findsWidgets);
      expect(tester.takeException(), isNull, reason: 'Laporan $width');
    }

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenu,
      size: const Size(390, 3000),
    );
    _expectOwnerChipContrast(tester, 'Semua', selected: true);
    await tester.tap(find.widgetWithText(OwnerChoiceChip, 'Habis'));
    await tester.pump();
    _expectOwnerChipContrast(tester, 'Habis', selected: true);
    _expectOwnerChipContrast(tester, 'Semua', selected: false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail laporan baca-saja tanpa aksi kasir dan WhatsApp', (
    tester,
  ) async {
    final orders = [
      fakeOwnerOrder(
        id: 'order-readonly',
        orderNumber: 'SLK-READ',
        createdAt: DateTime.now(),
        status: 'cooking',
        paymentStatus: 'waiting_confirmation',
        fulfillment: 'delivery',
      ),
    ];
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerReportDetailPath('order-readonly'),
      orders: orders,
    );

    expect(find.text('Detail Pesanan'), findsOneWidget);
    expect(find.textContaining('Detail laporan owner'), findsOneWidget);
    expect(find.text('Tandai Diantar'), findsNothing);
    expect(find.text('Konfirmasi Bayar'), findsNothing);
    expect(find.text('Chat'), findsNothing);
  });

  testWidgets('outlet owner meminta konfirmasi sebelum simpan', (tester) async {
    final repository = FakeOwnerRepository();
    await _pumpOwner(
      tester,
      repository,
      initialLocation: AppRoutes.ownerOutlet,
    );

    expect(find.text('Pengaturan Outlet'), findsWidgets);
    expect(find.text('Jam operasional'), findsOneWidget);
    expect(
      find.textContaining('Status saat ini: Buka sampai 22.00'),
      findsOneWidget,
    );
    expect(find.text('Jam buka'), findsOneWidget);
    expect(find.text('Jam tutup'), findsOneWidget);
    expect(find.text('Tutup sementara'), findsOneWidget);
    expect(find.text('Pilih Titik di Peta'), findsOneWidget);
    await tester.ensureVisible(find.text('Simpan Pengaturan Outlet'));
    await tester.tap(find.text('Simpan Pengaturan Outlet'));
    await tester.pumpAndSettle();

    expect(find.text('Simpan pengaturan outlet?'), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(repository.savedOutlet?.name, 'Seblak Lokuak');
    expect(repository.savedOutlet?.openingTime.label, '10.00');
    expect(repository.savedOutlet?.closingTime.label, '22.00');
    expect(repository.savedOutlet?.temporarilyClosed, isFalse);
    expect(repository.actions, contains('updateOutlet'));
  });

  testWidgets('mode kasir owner punya jalan kembali, kasir biasa tidak', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.kasir,
    );
    expect(find.text('Kembali ke Owner'), findsOneWidget);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.kasir,
      role: UserRole.kasir,
    );
    expect(find.text('Kembali ke Owner'), findsNothing);
  });

  testWidgets('filter owner inti dua kolom pada frame 480dp', (tester) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenu,
      size: const Size(480, 2600),
    );
    _expectSameRow(tester, 'Kategori', 'Urutan');
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptions,
      size: const Size(480, 3000),
    );
    _expectSameRow(tester, 'Grup', 'Tipe pilihan');
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerReports,
      size: const Size(480, 3000),
    );
    _expectSameRow(tester, 'Status pesanan', 'Status bayar');
    final statusPosition = _labelTopLeft(tester, 'Status pesanan');
    final fulfillmentPosition = _labelTopLeft(tester, 'Pengambilan');
    expect(
      (fulfillmentPosition.dx - statusPosition.dx).abs(),
      lessThanOrEqualTo(0.5),
    );
    expect(fulfillmentPosition.dy, greaterThan(statusPosition.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('form owner inti dua kolom pada viewport 390dp', (tester) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenuNew,
      size: const Size(390, 3000),
    );
    _expectSameRow(tester, 'Harga dasar (Rp)', 'Harga coret (Rp, opsional)');
    _expectSameRow(
      tester,
      'Badge (opsional)',
      'Estimasi masak (menit, opsional)',
    );
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptionGroupNew,
      size: const Size(390, 2200),
    );
    _expectSameRow(tester, 'Minimum dipilih', 'Maksimum dipilih (opsional)');
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptionNew,
      size: const Size(390, 2600),
    );
    _expectSameRow(tester, 'Tambahan harga (Rp)', 'Maksimal qty per menu');
    _expectSameRow(tester, 'Tag (opsional)', 'Icon key (opsional)');
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOutlet,
      size: const Size(390, 2600),
    );
    _expectSameRow(tester, 'Latitude', 'Longitude');
    _expectSameRow(tester, 'Ongkir dasar (Rp)', 'Biaya layanan (Rp)');
    _expectSameRow(
      tester,
      'Minimum gratis ongkir (Rp)',
      'Radius delivery maksimum (km)',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('pasangan owner fallback satu kolom pada 320dp dan teks besar', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenu,
      size: const Size(320, 2600),
    );
    _expectStacked(tester, 'Kategori', 'Urutan');
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenuNew,
      size: const Size(320, 3200),
    );
    _expectStacked(tester, 'Harga dasar (Rp)', 'Harga coret (Rp, opsional)');
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOutlet,
      size: const Size(360, 2800),
    );
    _expectSameRow(tester, 'Ongkir dasar (Rp)', 'Biaya layanan (Rp)');
    _expectStacked(
      tester,
      'Minimum gratis ongkir (Rp)',
      'Radius delivery maksimum (km)',
    );
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenu,
      size: const Size(480, 3000),
      textScale: 1.6,
    );
    _expectStacked(tester, 'Kategori', 'Urutan');
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenuNew,
      size: const Size(480, 3600),
      textScale: 1.6,
    );
    _expectStacked(tester, 'Harga dasar (Rp)', 'Harga coret (Rp, opsional)');
    expect(tester.takeException(), isNull);
  });

  testWidgets('form ubah menu berfoto scroll sampai grup opsi tanpa Infinity', (
    tester,
  ) async {
    final base = fakeOwnerSnapshot();
    final snapshot = OwnerSnapshot(
      categories: base.categories,
      menus: [
        const OwnerMenu(
          id: 'menu-1',
          slug: 'seblak-prasmanan',
          name: 'Seblak Prasmanan',
          description: 'Seblak prasmanan dengan pilihan isian.',
          categoryId: 'cat-seblak',
          basePrice: 12000,
          compareAtPrice: 15000,
          imageUrl: 'https://example.com/seblak-prasmanan.jpg',
          badge: 'Unggulan',
          cookTimeMinutes: 10,
          isAvailable: true,
          isFeatured: true,
          sortOrder: 10,
        ),
        ...base.menus.skip(1),
      ],
      groups: base.groups,
      options: base.options,
      menuGroupLinks: base.menuGroupLinks,
      menuOptionLinks: base.menuOptionLinks,
      outlet: base.outlet,
    );

    await _pumpOwner(
      tester,
      FakeOwnerRepository(snapshot: snapshot),
      initialLocation: AppRoutes.ownerMenuEditPath('menu-1'),
      size: const Size(480, 900),
    );
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Badge (opsional)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    _expectSameRow(
      tester,
      'Badge (opsional)',
      'Estimasi masak (menit, opsional)',
    );
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Grup & opsi yang ditawarkan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Urutan tampil'), findsNothing);
    expect(find.text('Tersedia'), findsOneWidget);
    expect(find.text('Menu unggulan'), findsOneWidget);
    expect(find.text('Level Pedas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('helper panjang membungkus pada pasangan dua kolom', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptionGroupNew,
      size: const Size(390, 2200),
    );
    _expectSameRow(tester, 'Minimum dipilih', 'Maksimum dipilih (opsional)');
    final groupHelper = find.text('Kosongkan bila tidak dibatasi.');
    expect(groupHelper, findsOneWidget);
    expect(tester.getSize(groupHelper).height, greaterThan(24));
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOutlet,
      size: const Size(390, 2600),
    );
    final outletHelper = find.text('Kosongkan bila tidak ada gratis ongkir.');
    expect(outletHelper, findsOneWidget);
    expect(tester.getSize(outletHelper).height, greaterThan(24));
    expect(tester.takeException(), isNull);
  });

  testWidgets('redesign owner A dan C konsisten pada shell dan komponen', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      size: const Size(480, 2600),
    );

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, OwnerPalette.background);
    final hero = tester.widget<Container>(
      find.descendant(
        of: find.byType(OwnerHeroCard),
        matching: find.byType(Container),
      ),
    );
    final heroDecoration = hero.decoration! as BoxDecoration;
    final heroGradient = heroDecoration.gradient! as LinearGradient;
    expect(heroGradient.colors, contains(OwnerPalette.chiliDark));
    expect(find.text('Omzet lunas hari ini'), findsOneWidget);

    await tester.tap(find.byTooltip('Buka menu owner'));
    await tester.pumpAndSettle();
    final drawer = tester.widget<Drawer>(find.byType(Drawer));
    expect(drawer.backgroundColor, OwnerPalette.drawer);
    final selectedMaterial = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('Ringkasan').last,
            matching: find.byType(Material),
          )
          .first,
    );
    expect(selectedMaterial.color, Colors.white);
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenu,
      size: const Size(480, 2600),
    );
    final selectedChip = tester.widget<OwnerChoiceChip>(
      find.widgetWithText(OwnerChoiceChip, 'Semua'),
    );
    expect(selectedChip.selected, isTrue);
    _expectOwnerChipContrast(tester, 'Semua', selected: true);
    final search = tester.widget<TextField>(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Cari nama menu',
      ),
    );
    expect(search.decoration?.fillColor, OwnerPalette.surface);
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenuNew,
      size: const Size(390, 3000),
    );
    final saveButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Simpan'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(
      saveButton.style?.backgroundColor?.resolve(<WidgetState>{}),
      OwnerPalette.chili,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('redesign owner tanpa overflow di lebar representatif', (
    tester,
  ) async {
    for (final width in [320.0, 360.0, 390.0, 480.0]) {
      await _pumpOwner(
        tester,
        FakeOwnerRepository(),
        size: Size(width, 3200),
        textScale: width == 320 ? 1.6 : 1,
      );
      expect(find.text('Omzet lunas hari ini'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Ringkasan $width');

      await _pumpOwner(
        tester,
        FakeOwnerRepository(),
        initialLocation: AppRoutes.ownerMenu,
        size: Size(width, 3200),
        textScale: width == 320 ? 1.6 : 1,
      );
      expect(find.text('Daftar menu'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Menu $width');

      await _pumpOwner(
        tester,
        FakeOwnerRepository(),
        initialLocation: AppRoutes.ownerMenuNew,
        size: Size(width, 4200),
        textScale: width == 320 ? 1.6 : 1,
      );
      expect(find.text('Informasi menu'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Form menu $width');
    }
  });

  testWidgets('polish owner ringkas, badge solid, dan kontras terbaca', (
    tester,
  ) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      size: const Size(480, 3200),
    );
    final statCard = find
        .ancestor(of: find.text('Nota lunas'), matching: find.byType(Material))
        .first;
    expect(tester.getSize(statCard).height, lessThanOrEqualTo(84));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is OwnerBadge && widget.tone == OwnerBadgeTone.success,
      ),
      findsWidgets,
    );
    expect(OwnerPalette.inkMuted.computeLuminance(), lessThan(0.12));
    expect(OwnerPalette.disabledInk.computeLuminance(), lessThan(0.16));
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenu,
      size: const Size(480, 2600),
    );
    final menuCard = find
        .ancestor(
          of: find.text('Seblak Original'),
          matching: find.byType(OwnerCard),
        )
        .first;
    // Kartu menu kini punya footer Ubah + naik/turun target 48.
    expect(tester.getSize(menuCard).height, lessThanOrEqualTo(168));
    final availableBadge = tester.widget<OwnerBadge>(
      find
          .descendant(
            of: menuCard,
            matching: find.byWidgetPredicate(
              (widget) => widget is OwnerBadge && widget.label == 'Tersedia',
            ),
          )
          .first,
    );
    expect(availableBadge.tone, OwnerBadgeTone.success);
    final badgeContainer = tester.widget<Container>(
      find
          .descendant(
            of: find.byWidget(availableBadge),
            matching: find.byType(Container),
          )
          .first,
    );
    final badgeDecoration = badgeContainer.decoration! as BoxDecoration;
    expect(badgeDecoration.color, OwnerPalette.success);
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptionGroupNew,
      size: const Size(390, 2200),
    );
    final helper = tester.widget<Text>(
      find.text('Kosongkan bila tidak dibatasi.'),
    );
    expect(helper.style?.color, OwnerPalette.inkMuted);
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenuNew,
      size: const Size(390, 4200),
    );
    final disabledOption = tester.widget<Text>(find.text('Level 1'));
    expect(disabledOption.style?.color, OwnerPalette.disabledInk);
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptions,
      size: const Size(320, 4200),
      textScale: 1.6,
    );
    expect(find.text('Grup Opsi'), findsOneWidget);
    expect(find.text('Daftar Opsi'), findsOneWidget);
    expect(find.text('Level Pedas'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'dropdown owner modern selebar field, terpilih bercheck, tetap bekerja',
    (tester) async {
      for (final width in [320.0, 390.0, 480.0]) {
        await _pumpOwner(
          tester,
          FakeOwnerRepository(),
          initialLocation: AppRoutes.ownerMenu,
          size: Size(width, 2600),
        );

        final fieldText = find.text('Urutan menu');
        expect(fieldText, findsOneWidget, reason: 'field Urutan $width');
        final fieldBottom = tester.getBottomLeft(fieldText).dy;
        await tester.tap(fieldText);
        await tester.pumpAndSettle();

        // Semua pilihan tampil, yang terpilih bercheck cabai dan berlatar
        // merah sangat muda, bukan blok abu default.
        for (final label in [
          'Urutan menu',
          'Nama A–Z',
          'Harga terendah',
          'Harga tertinggi',
        ]) {
          expect(find.text(label), findsWidgets, reason: '$label $width');
        }
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        final selectedItem = tester.widget<MenuItemButton>(
          find.ancestor(
            of: find.text('Urutan menu').last,
            matching: find.byType(MenuItemButton),
          ),
        );
        expect(
          selectedItem.style?.backgroundColor?.resolve(<WidgetState>{}),
          OwnerPalette.menuSelected,
        );
        expect(
          selectedItem.style?.iconColor?.resolve(<WidgetState>{}),
          OwnerPalette.chili,
        );
        final itemShape = selectedItem.style?.shape?.resolve(
          <WidgetState>{},
        ) as RoundedRectangleBorder;
        expect(itemShape.borderRadius, BorderRadius.circular(10));

        // Panel putih radius 16, membuka di bawah field (tidak menutup
        // label), dan lebarnya mengikuti field, bukan item terpanjang.
        final panel = find
            .ancestor(
              of: find.byType(MenuItemButton).first,
              matching: find.byType(Material),
            )
            .first;
        final panelMaterial = tester.widget<Material>(panel);
        expect(panelMaterial.color, OwnerPalette.surface);
        expect(panelMaterial.elevation, 10);
        final panelShape = panelMaterial.shape! as RoundedRectangleBorder;
        expect(panelShape.borderRadius, BorderRadius.circular(16));
        expect(panelShape.side.color, OwnerPalette.border);
        final panelRect = tester.getRect(panel);
        expect(panelRect.top, greaterThan(fieldBottom));
        expect(panelRect.left, greaterThanOrEqualTo(0));
        expect(panelRect.right, lessThanOrEqualTo(width));
        expect(panelRect.width, lessThanOrEqualTo(width - 32 + 1));
        if (width == 480) {
          // Dua kolom: panel selebar field kanan, jauh lebih sempit dari
          // halaman, tidak melebar seperti dropdown bawaan.
          expect(panelRect.width, lessThan(260));
          expect(panelRect.width, greaterThan(180));
        }
        expect(tester.takeException(), isNull, reason: 'dropdown $width');

        // Memilih tetap bekerja dan menu tertutup.
        await tester.tap(find.text('Harga terendah'));
        await tester.pumpAndSettle();
        expect(find.text('Harga terendah'), findsOneWidget);
        expect(find.text('Harga tertinggi'), findsNothing);
        expect(find.byIcon(Icons.check_rounded), findsNothing);
        expect(tester.takeException(), isNull, reason: 'pilih $width');
      }
    },
  );

  testWidgets('dropdown form dan popup aksi owner satu bahasa visual', (
    tester,
  ) async {
    // Dropdown form Kategori: terpilih bercheck, memilih mengganti nilai.
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenuNew,
      size: const Size(390, 4200),
    );
    await tester.tap(find.text('Seblak'));
    await tester.pumpAndSettle();
    expect(find.text('Paket Hemat'), findsOneWidget);
    expect(find.text('Musiman'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.tap(find.text('Paket Hemat'));
    await tester.pumpAndSettle();
    expect(find.text('Paket Hemat'), findsOneWidget);
    expect(find.text('Musiman'), findsNothing);
    expect(tester.takeException(), isNull);

    // Popup aksi titik tiga: ikon + teks, status bahaya merah gelap,
    // panel di dalam layar, aksi tetap bekerja.
    final repository = FakeOwnerRepository();
    await _pumpOwner(
      tester,
      repository,
      initialLocation: AppRoutes.ownerMenu,
      size: const Size(320, 2600),
    );
    await tester.tap(find.byTooltip('Aksi Seblak Original'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah menu'), findsOneWidget);
    expect(find.text('Tandai habis'), findsOneWidget);
    expect(find.text('Batalkan unggulan'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byIcon(Icons.remove_circle_outline_rounded), findsOneWidget);
    final dangerItem = tester.widget<MenuItemButton>(
      find.ancestor(
        of: find.text('Tandai habis'),
        matching: find.byType(MenuItemButton),
      ),
    );
    expect(
      dangerItem.style?.foregroundColor?.resolve(<WidgetState>{}),
      OwnerPalette.chiliDark,
    );
    final panel = find
        .ancestor(
          of: find.byType(MenuItemButton).first,
          matching: find.byType(Material),
        )
        .first;
    final panelRect = tester.getRect(panel);
    expect(panelRect.left, greaterThanOrEqualTo(0));
    expect(panelRect.right, lessThanOrEqualTo(320));
    expect(panelRect.width, 240);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Tandai habis'));
    await tester.pumpAndSettle();
    expect(repository.actions, contains('setMenuAvailable:menu-1:false'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail laporan owner bertema owner dan tetap baca-saja', (
    tester,
  ) async {
    final orders = [
      fakeOwnerOrder(
        id: 'order-owner-theme',
        orderNumber: 'SLK-THEME',
        createdAt: DateTime.now(),
        status: 'cooking',
        paymentStatus: 'waiting_confirmation',
        fulfillment: 'delivery',
      ),
    ];
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerReportDetailPath('order-owner-theme'),
      orders: orders,
    );

    expect(
      find.ancestor(
        of: find.byType(KasirOrderDetailPage),
        matching: find.byType(OwnerThemeScope),
      ),
      findsOneWidget,
    );
    final theme = Theme.of(tester.element(find.text('Detail Pesanan')));
    expect(theme.scaffoldBackgroundColor, OwnerPalette.background);
    expect(theme.colorScheme.surface, OwnerPalette.background);
    expect(theme.colorScheme.surfaceContainerLow, OwnerPalette.surface);
    expect(theme.extension<AppRadius>()?.base, 12);
    expect(
      theme.extension<AppStatusColors>()?.successContainer,
      OwnerPalette.success,
    );
    final statusPill = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Sedang Dimasak'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect((statusPill.decoration! as BoxDecoration).color, OwnerPalette.ink);
    expect(find.text('Tandai Diantar'), findsNothing);
    expect(find.text('Konfirmasi Bayar'), findsNothing);
    expect(find.text('Chat'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tema owner menutup sisa Material default', (tester) async {
    BorderRadius buttonRadius(ButtonStyle? style) {
      final shape = style?.shape?.resolve(<WidgetState>{});
      return (shape! as RoundedRectangleBorder).borderRadius as BorderRadius;
    }

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerCategories,
      size: const Size(480, 2600),
    );
    final theme = Theme.of(tester.element(find.byType(OwnerSortButton).first));
    expect(theme.focusColor, OwnerPalette.focusSurface);
    expect(theme.extension<AppRadius>()?.base, 12);
    final tooltipDecoration = theme.tooltipTheme.decoration! as BoxDecoration;
    expect(tooltipDecoration.color, OwnerPalette.drawer);
    expect(tooltipDecoration.borderRadius, BorderRadius.circular(10));
    expect(theme.tooltipTheme.textStyle?.color, Colors.white);
    expect(
      theme.scrollbarTheme.thumbColor?.resolve({WidgetState.hovered}),
      OwnerPalette.inkMuted,
    );
    expect(theme.scrollbarTheme.radius, const Radius.circular(999));
    expect(theme.textSelectionTheme.cursorColor, OwnerPalette.chili);
    expect(theme.textSelectionTheme.selectionHandleColor, OwnerPalette.chili);
    expect(theme.bottomSheetTheme.backgroundColor, OwnerPalette.surface);
    expect(theme.bottomSheetTheme.modalBackgroundColor, OwnerPalette.surface);
    final sheetShape = theme.bottomSheetTheme.shape! as RoundedRectangleBorder;
    expect(
      sheetShape.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(24)),
    );
    expect(theme.snackBarTheme.backgroundColor, OwnerPalette.drawer);
    final snackBar = ownerSnackBar('Tes owner');
    expect(snackBar.backgroundColor, OwnerPalette.drawer);
    expect(snackBar.behavior, SnackBarBehavior.floating);
    expect(
      (snackBar.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(12),
    );

    final sortButton = tester.widget<IconButton>(
      find
          .descendant(
            of: find.byType(OwnerSortButton).first,
            matching: find.byType(IconButton),
          )
          .first,
    );
    expect(buttonRadius(sortButton.style), BorderRadius.circular(12));
    // Visual tombol urutan 40 di dalam target OwnerSortButton 48.
    expect(
      sortButton.style?.backgroundColor?.resolve(<WidgetState>{}),
      Colors.transparent,
    );
    expect(
      sortButton.style?.minimumSize?.resolve(<WidgetState>{}),
      const Size(40, 40),
    );
    expect(
      tester.getSize(find.byType(OwnerSortButton).first),
      const Size(48, 48),
    );
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenuNew,
      size: const Size(390, 4200),
    );
    final saveButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Simpan'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(buttonRadius(saveButton.style), BorderRadius.circular(12));
    final field = tester.widget<TextField>(
      find
          .descendant(
            of: find.byType(AppTextField).first,
            matching: find.byType(TextField),
          )
          .first,
    );
    expect(field.decoration?.fillColor, OwnerPalette.surface);
    final fieldBorder = field.decoration?.border! as OutlineInputBorder;
    expect(
      fieldBorder.borderRadius,
      BorderRadius.circular(OwnerControlSize.formFieldRadius),
    );
    final focusedBorder =
        field.decoration?.focusedBorder! as OutlineInputBorder;
    expect(
      focusedBorder.borderRadius,
      BorderRadius.circular(OwnerControlSize.formFieldRadius),
    );
    expect(focusedBorder.borderSide.color, OwnerPalette.ink);
    final switchTile = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile).first,
    );
    expect(switchTile.inactiveThumbColor, Colors.white);
    expect(switchTile.inactiveTrackColor, OwnerPalette.switchTrackOff);
    final formTheme = Theme.of(tester.element(find.text('Simpan')));
    expect(formTheme.checkboxTheme.side?.color, OwnerPalette.inkMuted);
    expect(
      (formTheme.checkboxTheme.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(6),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('peta owner netral, peta pelanggan tetap global', (tester) async {
    BorderRadius buttonRadius(ButtonStyle? style) {
      final shape = style?.shape?.resolve(<WidgetState>{});
      return (shape! as RoundedRectangleBorder).borderRadius as BorderRadius;
    }

    Future<void> pumpPicker({required bool owner}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final sheet = AddressPickerSheet(
        addressLabel: 'Padang',
        address: 'Jl. Khatib Sulaiman, Padang',
        isLoading: false,
        hasError: false,
        onSearch: () {},
        onConfirm: () {},
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: owner
              ? OwnerThemeScope(
                  child: Scaffold(
                    body: Align(
                      alignment: Alignment.bottomCenter,
                      child: sheet,
                    ),
                  ),
                )
              : Scaffold(
                  body: Align(alignment: Alignment.bottomCenter, child: sheet),
                ),
        ),
      );
      await tester.pump();
    }

    List<Color?> containerColors() => tester
        .widgetList<Container>(find.byType(Container))
        .map((widget) => (widget.decoration as BoxDecoration?)?.color)
        .toList();

    await pumpPicker(owner: true);
    expect(containerColors(), contains(OwnerPalette.surface));
    expect(containerColors(), isNot(contains(const Color(0xFFFFF1E8))));
    final ownerSearchButton = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Cari'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(buttonRadius(ownerSearchButton.style), BorderRadius.circular(12));
    final ownerConfirmButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Konfirmasi'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(buttonRadius(ownerConfirmButton.style), BorderRadius.circular(12));
    expect(
      ownerConfirmButton.style?.backgroundColor?.resolve(<WidgetState>{}),
      OwnerPalette.chili,
    );
    expect(tester.takeException(), isNull);

    await pumpPicker(owner: false);
    expect(containerColors(), contains(const Color(0xFFFFF1E8)));
    final customerSearchButton = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Cari'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(buttonRadius(customerSearchButton.style), BorderRadius.circular(8));
    expect(tester.takeException(), isNull);

    Future<void> pumpSearch({required bool owner}) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: owner
                ? const OwnerThemeScope(
                    child: Scaffold(body: AddressSearchSheet()),
                  )
                : const Scaffold(body: AddressSearchSheet()),
          ),
        ),
      );
      await tester.pump();
    }

    await pumpSearch(owner: true);
    var searchField = tester.widget<TextField>(find.byType(TextField));
    expect(searchField.decoration?.fillColor, OwnerPalette.surface);
    expect(
      (searchField.decoration?.border! as OutlineInputBorder).borderRadius,
      BorderRadius.circular(12),
    );
    expect(
      (searchField.decoration?.focusedBorder! as OutlineInputBorder)
          .borderSide
          .color,
      OwnerPalette.ink,
    );
    expect(tester.takeException(), isNull);

    await pumpSearch(owner: false);
    searchField = tester.widget<TextField>(find.byType(TextField));
    expect(searchField.decoration?.fillColor, const Color(0xFFFFF1E8));
    expect(
      (searchField.decoration?.border! as OutlineInputBorder).borderRadius,
      BorderRadius.circular(8),
    );
    expect(
      (searchField.decoration?.focusedBorder! as OutlineInputBorder)
          .borderSide
          .color,
      const Color(0xFFFD6C00),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('owner 320dp text scale besar tanpa overflow', (tester) async {
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      size: const Size(320, 1800),
      textScale: 1.6,
    );

    expect(find.text('Ringkasan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('popup titik tiga rapat di bawah tombol dan rata kanan', (
    tester,
  ) async {
    for (final width in [320.0, 390.0, 480.0]) {
      final repository = FakeOwnerRepository();
      await _pumpOwner(
        tester,
        repository,
        initialLocation: AppRoutes.ownerMenu,
        size: Size(width, 1600),
      );
      final button = find.byTooltip('Aksi Seblak Original');
      final buttonRect = tester.getRect(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      final panel = find
          .ancestor(
            of: find.byType(MenuItemButton).first,
            matching: find.byType(Material),
          )
          .first;
      final panelRect = tester.getRect(panel);
      expect(panelRect.width, 240, reason: 'lebar panel $width');
      expect(
        panelRect.top - buttonRect.bottom,
        inInclusiveRange(0, 12),
        reason: 'jarak panel dari tombol $width',
      );
      expect(
        panelRect.right,
        closeTo(buttonRect.right, 0.5),
        reason: 'tepi kanan panel sejajar tombol $width',
      );
      expect(panelRect.left, greaterThanOrEqualTo(0), reason: 'kiri $width');
      expect(
        panelRect.right,
        lessThanOrEqualTo(width),
        reason: 'kanan di dalam layar $width',
      );
      expect(tester.takeException(), isNull, reason: 'popup $width');

      if (width == 390) {
        await tester.tap(find.text('Tandai habis'));
        await tester.pumpAndSettle();
        expect(repository.actions, contains('setMenuAvailable:menu-1:false'));
      } else {
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('Ubah menu'), findsNothing);
      }
    }
  });

  testWidgets('footer kartu grup opsi ringkas dan badge rata kanan', (
    tester,
  ) async {
    for (final (width, textScale) in [
      (320.0, 1.0),
      (360.0, 1.0),
      (390.0, 1.0),
      (480.0, 1.0),
      (320.0, 1.6),
    ]) {
      final base = fakeOwnerSnapshot();
      final repository = FakeOwnerRepository(
        snapshot: OwnerSnapshot(
          categories: base.categories,
          menus: base.menus,
          groups: const [
            OwnerOptionGroup(
              id: 'group-pedas',
              slug: 'level-pedas',
              name: 'Pilihan Kuah Rempah Sangat Pedas Sekali',
              type: 'single',
              isRequired: true,
              minSelect: 1,
              maxSelect: 1,
              sortOrder: 10,
            ),
            OwnerOptionGroup(
              id: 'group-topping',
              slug: 'topping',
              name: 'Topping',
              type: 'multi',
              isRequired: false,
              minSelect: 0,
              sortOrder: 20,
            ),
          ],
          options: base.options,
          menuGroupLinks: base.menuGroupLinks,
          menuOptionLinks: base.menuOptionLinks,
          outlet: base.outlet,
        ),
      );
      await _pumpOwner(
        tester,
        repository,
        initialLocation: AppRoutes.ownerOptions,
        size: Size(width, 2600),
        textScale: textScale,
      );

      final card = find
          .ancestor(
            of: find.text('Pilihan Kuah Rempah Sangat Pedas Sekali'),
            matching: find.byType(OwnerCard),
          )
          .first;
      final cardRect = tester.getRect(card);
      final badgeRect = tester.getRect(
        find
            .ancestor(
              of: find.text('1 opsi').first,
              matching: find.byType(OwnerBadge),
            )
            .first,
      );
      // Padding kartu md = 12; badge jumlah menempel tepi kanan konten.
      expect(
        badgeRect.right,
        closeTo(cardRect.right - 12, 1),
        reason: 'badge rata kanan $width scale $textScale',
      );

      final editButton = find
          .ancestor(
            of: find.text('Ubah').first,
            matching: find.byType(OutlinedButton),
          )
          .first;
      final editRect = tester.getRect(editButton);
      final up = find.byTooltip(
        'Naikkan urutan Pilihan Kuah Rempah Sangat Pedas Sekali',
      );
      final down = find.byTooltip(
        'Turunkan urutan Pilihan Kuah Rempah Sangat Pedas Sekali',
      );
      final delete = find.byTooltip(
        'Hapus grup Pilihan Kuah Rempah Sangat Pedas Sekali',
      );
      Finder iconButtonOf(Finder tooltip) =>
          find.ancestor(of: tooltip, matching: find.byType(IconButton)).first;
      final upRect = tester.getRect(iconButtonOf(up));
      final downRect = tester.getRect(iconButtonOf(down));
      final deleteRect = tester.getRect(iconButtonOf(delete));

      expect(editRect.left, closeTo(cardRect.left + 12, 1));
      expect(deleteRect.right, closeTo(cardRect.right - 12, 1));
      expect(editRect.right, lessThan(upRect.left));
      expect(upRect.right, lessThanOrEqualTo(downRect.left));
      expect(downRect.right, lessThanOrEqualTo(deleteRect.left));
      // Visual ikon footer 40, target sentuhnya tetap 48.
      expect(deleteRect.width, 40, reason: 'hapus visual ringkas');
      expect(deleteRect.height, 40);
      expect(upRect.width, 40);
      expect(downRect.width, 40);
      expect(downRect.left - upRect.right, closeTo(8, 0.5));
      expect(deleteRect.left - downRect.right, closeTo(8, 0.5));
      for (final target in [up, down, delete]) {
        final targetRect = tester.getRect(
          find.ancestor(of: target, matching: find.byType(OwnerSortButton)),
        );
        expect(targetRect.width, 48, reason: 'target footer 48');
        expect(targetRect.height, 48, reason: 'target footer 48');
      }
      expect(find.text('Hapus'), findsNothing);
      // Grup pertama: naik disabled, turun aktif. Grup terakhir sebaliknya.
      expect(tester.widget<IconButton>(iconButtonOf(up)).onPressed, isNull);
      expect(
        tester.widget<IconButton>(iconButtonOf(down)).onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<IconButton>(
              iconButtonOf(find.byTooltip('Turunkan urutan Topping')),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull, reason: 'footer $width');

      if (width == 390 && textScale == 1) {
        await tester.tap(down);
        await tester.pumpAndSettle();
        expect(
          repository.actions,
          contains('reorderOptionGroups:group-topping,group-pedas'),
        );
        await tester.tap(delete);
        await tester.pumpAndSettle();
        expect(find.text('Hapus grup opsi?'), findsOneWidget);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(
          repository.actions.where((a) => a.startsWith('deleteOptionGroup')),
          isEmpty,
        );
        await tester.tap(editButton);
        await tester.pumpAndSettle();
        expect(find.text('Ubah Grup Opsi'), findsOneWidget);
      }
    }
  });

  testWidgets('footer item opsi dan kategori memakai pola yang sama', (
    tester,
  ) async {
    Finder iconButtonOf(String tooltip) => find
        .ancestor(
          of: find.byTooltip(tooltip),
          matching: find.byType(IconButton),
        )
        .first;
    final repository = FakeOwnerRepository();
    await _pumpOwner(
      tester,
      repository,
      initialLocation: AppRoutes.ownerOptions,
      size: const Size(320, 2600),
      textScale: 1.6,
    );
    // Telur satu-satunya opsi aktif tampil di grup topping bersama Keju;
    // urutan dalam grup: Telur dulu, Keju sesudahnya.
    expect(
      tester.widget<IconButton>(iconButtonOf('Naikkan urutan Telur')).onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(iconButtonOf('Turunkan urutan Telur'))
          .onPressed,
      isNotNull,
    );
    expect(find.byTooltip('Hapus opsi Telur'), findsOneWidget);
    expect(tester.getRect(iconButtonOf('Hapus opsi Telur')).width, 40);
    expect(
      tester
          .getRect(
            find.ancestor(
              of: find.byTooltip('Hapus opsi Telur'),
              matching: find.byType(OwnerSortButton),
            ),
          )
          .width,
      48,
    );
    expect(tester.takeException(), isNull);

    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerCategories,
      size: const Size(320, 2600),
      textScale: 1.6,
    );
    expect(
      tester
          .widget<IconButton>(iconButtonOf('Naikkan urutan Seblak'))
          .onPressed,
      isNull,
    );
    expect(find.byTooltip('Hapus kategori Seblak'), findsOneWidget);
    expect(tester.getRect(iconButtonOf('Hapus kategori Seblak')).width, 40);
    expect(find.text('Hapus'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('footer menu naik turun dalam kategori dan filter aman', (
    tester,
  ) async {
    Finder iconButtonOf(String tooltip) => find
        .ancestor(
          of: find.byTooltip(tooltip),
          matching: find.byType(IconButton),
        )
        .first;

    for (final (width, textScale) in [
      (320.0, 1.0),
      (360.0, 1.0),
      (390.0, 1.0),
      (480.0, 1.0),
      (320.0, 1.6),
    ]) {
      await _pumpOwner(
        tester,
        FakeOwnerRepository(),
        initialLocation: AppRoutes.ownerMenu,
        size: Size(width, 3200),
        textScale: textScale,
      );
      expect(
        tester
            .widget<IconButton>(iconButtonOf('Naikkan urutan Seblak Original'))
            .onPressed,
        isNull,
        reason: 'menu pertama kategori $width scale $textScale',
      );
      expect(
        tester
            .widget<IconButton>(iconButtonOf('Turunkan urutan Seblak Telur'))
            .onPressed,
        isNull,
        reason: 'menu terakhir kategori $width scale $textScale',
      );
      expect(
        tester
            .widget<IconButton>(iconButtonOf('Naikkan urutan Paket Berdua'))
            .onPressed,
        isNull,
        reason: 'satu-satunya menu kategori $width scale $textScale',
      );
      final target = tester.getRect(
        find.ancestor(
          of: find.byTooltip('Turunkan urutan Seblak Original'),
          matching: find.byType(OwnerSortButton),
        ),
      );
      expect(target.width, 48);
      expect(target.height, 48);
      expect(tester.takeException(), isNull, reason: 'menu $width');
    }

    final repository = FakeOwnerRepository();
    await _pumpOwner(
      tester,
      repository,
      initialLocation: AppRoutes.ownerMenu,
      size: const Size(390, 3200),
    );
    await tester.tap(find.byTooltip('Turunkan urutan Seblak Original'));
    await tester.pumpAndSettle();
    expect(repository.actions, contains('reorderMenus:menu-2,menu-1'));
    expect(repository.snapshot.menuById('menu-2')?.sortOrder, 10);
    expect(repository.snapshot.menuById('menu-1')?.sortOrder, 20);

    // Search hanya menampilkan Telur; tetangga naiknya tetap Original dari
    // kategori penuh, bukan hasil filter.
    final filteredRepository = FakeOwnerRepository();
    await _pumpOwner(
      tester,
      filteredRepository,
      initialLocation: AppRoutes.ownerMenu,
      size: const Size(390, 3200),
    );
    await tester.enterText(find.byType(TextField).first, 'Telur');
    await tester.pumpAndSettle();
    expect(find.text('Seblak Original'), findsNothing);
    expect(
      tester
          .widget<IconButton>(iconButtonOf('Naikkan urutan Seblak Telur'))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.byTooltip('Naikkan urutan Seblak Telur'));
    await tester.pumpAndSettle();
    expect(filteredRepository.actions, contains('reorderMenus:menu-2,menu-1'));

    // Popup titik tiga tetap membuka aksi existing.
    await tester.tap(find.byTooltip('Aksi Seblak Telur'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah menu'), findsOneWidget);
    expect(find.text('Tandai tersedia'), findsOneWidget);
    expect(find.text('Jadikan unggulan'), findsOneWidget);
  });

  testWidgets('judul item opsi rapat dengan metadata', (tester) async {
    for (final (width, textScale) in [
      (320.0, 1.0),
      (360.0, 1.0),
      (390.0, 1.0),
      (480.0, 1.0),
      (320.0, 1.6),
    ]) {
      final base = fakeOwnerSnapshot();
      final repository = FakeOwnerRepository(
        snapshot: OwnerSnapshot(
          categories: base.categories,
          menus: base.menus,
          groups: const [
            OwnerOptionGroup(
              id: 'group-kuah',
              slug: 'kuah',
              name: 'Pilihan Kuah',
              type: 'single',
              isRequired: true,
              minSelect: 1,
              maxSelect: 1,
              sortOrder: 0,
            ),
          ],
          options: const [
            OwnerOption(
              id: 'option-nyemek',
              groupId: 'group-kuah',
              slug: 'nyemek',
              name: 'Kuah Nyemek Gurih',
              description: '',
              priceDelta: 0,
              isRecommended: true,
              maxQty: 1,
              sortOrder: 0,
              isActive: true,
              tag: 'Favorit',
            ),
            OwnerOption(
              id: 'option-panjang',
              groupId: 'group-kuah',
              slug: 'kuah-rempah-sangat-pedas-sekali',
              name: 'Kuah Rempah Sangat Pedas Sekali',
              description: '',
              priceDelta: 3500,
              isRecommended: false,
              maxQty: 1,
              sortOrder: 10,
              isActive: false,
            ),
          ],
          menuGroupLinks: base.menuGroupLinks,
          menuOptionLinks: base.menuOptionLinks,
          outlet: base.outlet,
        ),
      );
      await _pumpOwner(
        tester,
        repository,
        initialLocation: AppRoutes.ownerOptions,
        size: Size(width, 2600),
        textScale: textScale,
      );

      final title = find.text('Kuah Nyemek Gurih');
      final metadata = find.text('Favorit / Pilihan Kuah');
      final card = find
          .ancestor(of: title, matching: find.byType(OwnerCard))
          .first;
      final cardRect = tester.getRect(card);
      final titleRect = tester.getRect(title);
      final metadataRect = tester.getRect(metadata);
      final switchRect = tester.getRect(
        find.descendant(of: card, matching: find.byType(Switch)).first,
      );
      final badgeRect = tester.getRect(
        find
            .ancestor(
              of: find.descendant(of: card, matching: find.text('Aktif')),
              matching: find.byType(OwnerBadge),
            )
            .first,
      );
      final priceRect = tester.getRect(find.text('Tanpa tambahan'));

      // Regresi screenshot: switch tidak boleh lagi mendorong metadata
      // jauh dari judul; keduanya satu kolom teks bergaris kiri sama.
      expect(
        metadataRect.top - titleRect.bottom,
        inInclusiveRange(0, 6),
        reason: 'jarak judul-metadata $width scale $textScale',
      );
      expect(
        (metadataRect.left - titleRect.left).abs(),
        lessThanOrEqualTo(0.5),
        reason: 'garis kiri judul-metadata $width scale $textScale',
      );
      expect(
        badgeRect.top - metadataRect.bottom,
        inInclusiveRange(6, 12),
        reason: 'jarak metadata-badge $width scale $textScale',
      );
      expect(badgeRect.left, closeTo(titleRect.left, 0.5));
      expect(priceRect.right, closeTo(cardRect.right - 12, 1));
      expect(switchRect.right, closeTo(cardRect.right - 12, 1));
      expect(titleRect.right, lessThanOrEqualTo(switchRect.left + 0.5));
      expect(find.byTooltip('Hapus opsi Kuah Nyemek Gurih'), findsOneWidget);
      expect(find.text('Kuah Rempah Sangat Pedas Sekali'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'kartu opsi $width');

      if (width == 390 && textScale == 1) {
        // Pola lama sekitar 168dp; blok judul rapat harus lebih pendek.
        expect(cardRect.height, lessThanOrEqualTo(160));
        await tester.tap(
          find.descendant(of: card, matching: find.byType(Switch)).first,
        );
        await tester.pumpAndSettle();
        expect(
          repository.actions,
          contains('setOptionActive:option-nyemek:false'),
        );
      }
    }
  });
  testWidgets('kontrol owner ringkas visual kecil target tetap 48', (
    tester,
  ) async {
    for (final width in [320.0, 360.0, 390.0, 480.0]) {
      await _pumpOwner(
        tester,
        FakeOwnerRepository(),
        initialLocation: AppRoutes.ownerOptions,
        size: Size(width, 3000),
      );

      // Search dan dropdown filter visual 46. Search diukur dari border
      // yang dicat, bukan tinggi widget TextField.
      final searchBorderRect = _inputBorderRect(
        tester,
        find.byType(TextField).first,
      );
      expect(searchBorderRect.height, 46, reason: 'border search $width');
      final searchDecoration = tester
          .widget<TextField>(find.byType(TextField).first)
          .decoration!;
      expect(searchDecoration.contentPadding, OwnerControlSize.fieldPadding);
      expect(
        (searchDecoration.border! as OutlineInputBorder).borderRadius,
        BorderRadius.circular(OwnerControlSize.searchRadius),
      );
      final dropdownText = find.text('Semua grup');
      final dropdownMaterial = find
          .ancestor(of: dropdownText, matching: find.byType(Material))
          .first;
      expect(
        tester.getSize(dropdownMaterial).height,
        46,
        reason: 'dropdown ringkas $width',
      );

      // Chip visual pill 40, layout/target 48, tap di area transparan
      // atas pill tetap memilih.
      final chip = find.widgetWithText(OwnerChoiceChip, 'Opsi aktif');
      final chipRect = tester.getRect(chip);
      final chipMaterial = find
          .descendant(of: chip, matching: find.byType(Material))
          .first;
      expect(chipRect.height, 48, reason: 'target chip $width');
      expect(
        tester.getSize(chipMaterial).height,
        40,
        reason: 'visual chip $width',
      );
      await tester.tapAt(Offset(chipRect.center.dx, chipRect.top + 2));
      await tester.pumpAndSettle();
      _expectOwnerChipContrast(tester, 'Opsi aktif', selected: true);
      expect(tester.takeException(), isNull, reason: 'kontrol $width');
    }

    // Tombol hapus pencarian target 48 di dalam field visual 46.
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptions,
      size: const Size(390, 3000),
    );
    await tester.enterText(find.byType(TextField).first, 'keju');
    await tester.pumpAndSettle();
    final clearButton = find.ancestor(
      of: find.byTooltip('Hapus pencarian'),
      matching: find.byType(IconButton),
    );
    expect(tester.getSize(clearButton), const Size(48, 48));
    expect(
      _inputBorderRect(tester, find.byType(TextField).first).height,
      46,
      reason: 'border search dengan tombol hapus',
    );
    await tester.tap(clearButton);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      isEmpty,
    );

    // Item panel dropdown visual 44, layout/target 48.
    await tester.tap(find.text('Semua grup'));
    await tester.pumpAndSettle();
    final item = tester.widget<MenuItemButton>(
      find.byType(MenuItemButton).first,
    );
    expect(
      item.style?.minimumSize?.resolve(<WidgetState>{})?.height,
      OwnerControlSize.menuItemVisualHeight,
    );
    expect(
      tester.getSize(find.byType(MenuItemButton).first).height,
      greaterThanOrEqualTo(48),
    );
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();

    // Field form owner lebih lega dari search/dropdown. Yang diukur adalah
    // rect _BorderContainer yang dicat InputDecorator, bukan token atau
    // tinggi total TextFormField yang dapat menyembunyikan ruang kosong dan
    // helper/error di bawah border.
    for (final width in [320.0, 360.0, 390.0, 480.0]) {
      await _pumpOwner(
        tester,
        FakeOwnerRepository(),
        initialLocation: AppRoutes.ownerOptionGroupNew,
        size: Size(width, 3000),
      );

      final nameField = find.widgetWithText(OwnerTextField, 'Nama grup');
      final nameBorderRect = _inputBorderRect(tester, nameField);
      expect(
        nameBorderRect.height,
        closeTo(50, 0.01),
        reason: 'border Nama grup $width',
      );
      final editableRect = tester.getRect(
        find.descendant(of: nameField, matching: find.byType(EditableText)),
      );
      expect(
        editableRect.center.dy,
        closeTo(nameBorderRect.center.dy, 0.01),
        reason: 'teks Nama grup tengah $width',
      );
      expect(
        tester.getRect(find.text('Contoh: Level Pedas')).left -
            nameBorderRect.left,
        closeTo(16, 0.01),
        reason: 'padding kiri Nama grup $width',
      );

      // Helper berada di bawah border dan tidak boleh memakan tinggi border.
      final maximumField = find.widgetWithText(
        OwnerTextField,
        'Maksimum dipilih (opsional)',
      );
      final maximumBorderRect = _inputBorderRect(tester, maximumField);
      expect(
        maximumBorderRect.height,
        closeTo(50, 0.01),
        reason: 'border field ber-helper $width',
      );
      final helperRect = tester.getRect(
        find.text('Kosongkan bila tidak dibatasi.'),
      );
      expect(
        helperRect.top,
        greaterThanOrEqualTo(maximumBorderRect.bottom),
        reason: 'helper tidak overlap border $width',
      );
      expect(
        helperRect.left - maximumBorderRect.left,
        closeTo(16, 0.01),
        reason: 'inset helper $width',
      );
      expect(tester.takeException(), isNull, reason: 'form grup $width');
    }

    // Error validasi juga di bawah border; border satu baris tetap 50.
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptionGroupNew,
      size: const Size(390, 3000),
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    final errorNameField = find.widgetWithText(OwnerTextField, 'Nama grup');
    final errorBorderRect = _inputBorderRect(tester, errorNameField);
    expect(
      errorBorderRect.height,
      closeTo(50, 0.01),
      reason: 'border Nama grup saat error',
    );
    final errorRect = tester.getRect(find.text('Nama grup wajib diisi.'));
    expect(errorRect.top, greaterThanOrEqualTo(errorBorderRect.bottom));

    // Dekorasi form: contentPadding horizontal 12 + inputGap Flutter 4
    // menghasilkan inset visual 16; radius 14 pada semua state.
    final formDecoration = tester
        .widget<TextField>(
          find
              .descendant(of: errorNameField, matching: find.byType(TextField))
              .first,
        )
        .decoration!;
    expect(
      formDecoration.contentPadding,
      const EdgeInsets.only(left: 12, right: 12, top: 15, bottom: 15),
    );
    for (final border in [
      formDecoration.border,
      formDecoration.enabledBorder,
      formDecoration.focusedBorder,
      formDecoration.errorBorder,
      formDecoration.focusedErrorBorder,
      formDecoration.disabledBorder,
    ]) {
      expect(
        (border! as OutlineInputBorder).borderRadius,
        BorderRadius.circular(14),
      );
    }
    final saveRect = tester.getRect(
      find.ancestor(
        of: find.text('Simpan'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(saveRect.height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);

    // Multiline tumbuh di atas 50, tidak dikunci setinggi satu baris.
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerMenuNew,
      size: const Size(390, 4200),
    );
    final descriptionField = find.widgetWithText(OwnerTextField, 'Deskripsi');
    expect(
      _inputBorderRect(tester, descriptionField).height,
      greaterThan(50),
      reason: 'border multiline tumbuh',
    );
    expect(tester.takeException(), isNull);

    // Text scale besar boleh menumbuhkan border agar teks tidak terpotong,
    // tetapi helper tetap di bawah dan tidak ada overflow.
    await _pumpOwner(
      tester,
      FakeOwnerRepository(),
      initialLocation: AppRoutes.ownerOptionGroupNew,
      size: const Size(320, 3600),
      textScale: 1.6,
    );
    final scaledNameBorderRect = _inputBorderRect(
      tester,
      find.widgetWithText(OwnerTextField, 'Nama grup'),
    );
    expect(scaledNameBorderRect.height, greaterThanOrEqualTo(50));
    final scaledMaximumBorderRect = _inputBorderRect(
      tester,
      find.widgetWithText(OwnerTextField, 'Maksimum dipilih (opsional)'),
    );
    expect(scaledMaximumBorderRect.height, greaterThanOrEqualTo(50));
    expect(
      tester.getRect(find.text('Kosongkan bila tidak dibatasi.')).top,
      greaterThanOrEqualTo(scaledMaximumBorderRect.bottom),
    );
    expect(tester.takeException(), isNull);
  });
}
