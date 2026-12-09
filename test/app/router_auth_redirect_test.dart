import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/app.dart';
import 'package:lokuak/app/router/app_router.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';

import '../helpers/auth_fakes.dart';
import '../helpers/test_fonts.dart';

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  required String userId,
  required UserRole role,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        supabaseConfiguredProvider.overrideWithValue(true),
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            current: AuthIdentity(id: userId, email: '$userId@lokuak.dev'),
          ),
        ),
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository(profiles: {userId: testProfile(userId, role)}),
        ),
      ],
      child: const LokuakApp(),
    ),
  );
  await tester.pumpAndSettle();

  return ProviderScope.containerOf(tester.element(find.byType(LokuakApp)));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('owner diarahkan ke placeholder staf dan tidak bisa ke shell', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-owner',
      role: UserRole.owner,
    );

    expect(find.text('Dasbor Owner'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);

    container.read(appRouterProvider).go('/home');
    await tester.pumpAndSettle();

    expect(find.text('Dasbor Owner'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
  });

  testWidgets('kasir memakai placeholder staf', (tester) async {
    await pumpApp(tester, userId: 'uuid-kasir', role: UserRole.kasir);

    expect(find.text('Dasbor Kasir'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
  });

  testWidgets('pelanggan tetap di shell pelanggan', (tester) async {
    await pumpApp(tester, userId: 'uuid-user', role: UserRole.user);

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Dasbor Staf'), findsNothing);
  });
}
