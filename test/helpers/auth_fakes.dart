import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/domain/repositories/auth_repository.dart';
import 'package:lokuak/features/profile/domain/entities/user_profile.dart';
import 'package:lokuak/features/profile/domain/repositories/profile_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.current, this.signInResult});

  AuthIdentity? current;
  AuthIdentity? signInResult;
  AuthIdentity? signUpResult;
  Object? signInError;

  @override
  AuthIdentity? get currentUser => current;

  @override
  Stream<AuthIdentity?> authStateChanges() => const Stream.empty();

  @override
  Future<AuthIdentity> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final error = signInError;
    if (error != null) throw error;
    return signInResult!;
  }

  @override
  Future<AuthIdentity?> signUp({
    required String email,
    required String password,
    String? fullName,
  }) async => signUpResult;

  @override
  Future<void> signOut() async {
    current = null;
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({Map<String, UserProfile> profiles = const {}})
    : profiles = {...profiles};

  final Map<String, UserProfile> profiles;

  int updatePhoneCalls = 0;

  @override
  Future<UserProfile?> fetchProfile(String userId) async => profiles[userId];

  @override
  Future<UserProfile> updateProfile({
    required String userId,
    required String fullName,
    required String username,
    required String phone,
    String? avatarUrl,
  }) async {
    final profile = UserProfile(
      id: userId,
      role: profiles[userId]?.role ?? UserRole.user,
      createdAt: DateTime.utc(2026, 1, 1),
      fullName: fullName,
      username: username,
      phone: phone,
      avatarUrl: avatarUrl,
    );
    profiles[userId] = profile;
    return profile;
  }

  @override
  Future<UserProfile> updatePhone({
    required String userId,
    required String phone,
  }) async {
    updatePhoneCalls++;
    final existing = profiles[userId];
    final profile = UserProfile(
      id: userId,
      role: existing?.role ?? UserRole.user,
      createdAt: existing?.createdAt ?? DateTime.utc(2026, 1, 1),
      fullName: existing?.fullName,
      username: existing?.username,
      phone: phone.trim(),
      avatarUrl: existing?.avatarUrl,
    );
    profiles[userId] = profile;
    return profile;
  }
}

UserProfile testProfile(String id, UserRole role) => UserProfile(
  id: id,
  role: role,
  createdAt: DateTime.utc(2026, 1, 1),
  fullName: 'Pengguna Uji',
);
