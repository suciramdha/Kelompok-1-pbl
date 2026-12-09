import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';

import '../../helpers/auth_fakes.dart';

ProviderContainer _container({
  required FakeAuthRepository auth,
  required FakeProfileRepository profile,
}) {
  final container = ProviderContainer.test(
    overrides: [
      supabaseConfiguredProvider.overrideWithValue(true),
      authRepositoryProvider.overrideWithValue(auth),
      profileRepositoryProvider.overrideWithValue(profile),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('UserRole', () {
    test('nilai tak dikenal diperlakukan sebagai user', () {
      expect(UserRole.parse('owner'), UserRole.owner);
      expect(UserRole.parse('kasir'), UserRole.kasir);
      expect(UserRole.parse('user'), UserRole.user);
      expect(UserRole.parse(null), UserRole.user);
      expect(UserRole.parse('admin'), UserRole.user);
    });

    test('hanya kasir dan owner yang dianggap staf', () {
      expect(UserRole.user.isStaff, isFalse);
      expect(UserRole.kasir.isStaff, isTrue);
      expect(UserRole.owner.isStaff, isTrue);
    });
  });

  group('AuthController', () {
    test('tanpa sesi menghasilkan null', () async {
      final container = _container(
        auth: FakeAuthRepository(),
        profile: FakeProfileRepository(),
      );

      expect(await container.read(authControllerProvider.future), isNull);
    });

    test('memulihkan sesi dan memakai role nyata dari profiles', () async {
      const identity = AuthIdentity(id: 'uuid-owner', email: 'owner@lokuak.id');
      final container = _container(
        auth: FakeAuthRepository(current: identity),
        profile: FakeProfileRepository(
          profiles: {'uuid-owner': testProfile('uuid-owner', UserRole.owner)},
        ),
      );

      final session = await container.read(authControllerProvider.future);

      expect(session?.email, 'owner@lokuak.id');
      expect(session?.role, UserRole.owner);
      expect(session?.isStaff, isTrue);
    });

    test('profil belum ada jatuh ke role user, bukan staf', () async {
      final container = _container(
        auth: FakeAuthRepository(
          current: const AuthIdentity(id: 'uuid-baru', email: 'baru@lokuak.id'),
        ),
        profile: FakeProfileRepository(),
      );

      final session = await container.read(authControllerProvider.future);

      expect(session?.role, UserRole.user);
      expect(session?.isStaff, isFalse);
    });

    test('login memperbarui sesi dari role profil', () async {
      final container = _container(
        auth: FakeAuthRepository(
          signInResult: const AuthIdentity(id: 'uuid-kasir'),
        ),
        profile: FakeProfileRepository(
          profiles: {'uuid-kasir': testProfile('uuid-kasir', UserRole.kasir)},
        ),
      );
      await container.read(authControllerProvider.future);

      await container
          .read(authControllerProvider.notifier)
          .signInWithPassword(email: 'kasir@lokuak.id', password: 'rahasia');

      final session = container.read(authControllerProvider).value;
      expect(session?.id, 'uuid-kasir');
      expect(session?.role, UserRole.kasir);
    });

    test('kredensial salah diteruskan sebagai AuthenticationFailed', () async {
      final container = _container(
        auth: FakeAuthRepository()..signInError = const AuthenticationFailed(),
        profile: FakeProfileRepository(),
      );
      await container.read(authControllerProvider.future);

      await expectLater(
        container
            .read(authControllerProvider.notifier)
            .signInWithPassword(email: 'salah@lokuak.id', password: 'salah'),
        throwsA(isA<AuthenticationFailed>()),
      );
      expect(container.read(authControllerProvider).value, isNull);
    });

    test('signUp tanpa sesi menandakan konfirmasi email masih aktif', () async {
      final container = _container(
        auth: FakeAuthRepository(),
        profile: FakeProfileRepository(),
      );
      await container.read(authControllerProvider.future);

      await expectLater(
        container
            .read(authControllerProvider.notifier)
            .signUp(email: 'baru@lokuak.id', password: 'rahasia123'),
        throwsA(isA<EmailNotConfirmed>()),
      );
      expect(container.read(authControllerProvider).value, isNull);
    });

    test('signOut mengosongkan sesi', () async {
      const identity = AuthIdentity(id: 'uuid-user');
      final container = _container(
        auth: FakeAuthRepository(current: identity),
        profile: FakeProfileRepository(
          profiles: {'uuid-user': testProfile('uuid-user', UserRole.user)},
        ),
      );
      await container.read(authControllerProvider.future);
      expect(container.read(sessionProvider), isNotNull);

      await container.read(authControllerProvider.notifier).signOut();

      expect(container.read(sessionProvider), isNull);
    });
  });
}
