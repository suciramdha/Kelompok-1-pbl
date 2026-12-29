import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../auth/domain/entities/auth_session.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/profile_avatar_image.dart';
import '../../domain/entities/user_profile.dart';
import '../models/profile_data.dart';

/// Profil pengguna dari tabel `profiles` + email sesi. `null` = belum login.
class ProfileController extends AsyncNotifier<ProfileData?> {
  @override
  Future<ProfileData?> build() async {
    final session = ref.watch(sessionProvider);
    if (session == null) return null;
    return _load(session);
  }

  Future<ProfileData?> _load(AuthSession session) async {
    final profile = await ref
        .read(profileRepositoryProvider)
        .fetchProfile(session.id);
    if (profile == null) throw const NotFound();
    return ProfileData.fromProfile(profile, email: session.email);
  }

  Future<void> reload() async {
    final session = ref.read(sessionProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      if (session == null) return null;
      return _load(session);
    });
  }

  /// Menyimpan profil; [avatarDraft] mengganti foto, [removeAvatar]
  /// menghapusnya, dan tanpa keduanya foto yang ada dipertahankan.
  Future<void> saveProfile({
    required String name,
    required String username,
    required String phone,
    ProfileAvatarImageDraft? avatarDraft,
    bool removeAvatar = false,
  }) async {
    final session = ref.read(sessionProvider);
    if (session == null) throw const AuthRequired();

    final updated = await ref
        .read(profileRepositoryProvider)
        .updateProfile(
          userId: session.id,
          fullName: name,
          username: normalizeProfileUsername(username),
          phone: phone,
          avatarDraft: avatarDraft,
          removeAvatar: removeAvatar,
        );
    state = AsyncData(ProfileData.fromProfile(updated, email: session.email));
  }

  Future<void> savePhone(String phone) async {
    final session = ref.read(sessionProvider);
    if (session == null) throw const AuthRequired();

    final updated = await ref
        .read(profileRepositoryProvider)
        .updatePhone(userId: session.id, phone: phone);
    state = AsyncData(ProfileData.fromProfile(updated, email: session.email));
  }
}

final profileProvider = AsyncNotifierProvider<ProfileController, ProfileData?>(
  ProfileController.new,
);
