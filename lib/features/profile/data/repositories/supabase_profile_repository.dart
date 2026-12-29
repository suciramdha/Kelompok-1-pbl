import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../domain/entities/profile_avatar_image.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  static const _columns =
      'id, role, full_name, username, phone, avatar_url, created_at';

  @override
  Future<UserProfile?> fetchProfile(String userId) async {
    return _guard(() async {
      final row = await supabaseClient
          .from('profiles')
          .select(_columns)
          .eq('id', userId)
          .maybeSingle();
      return row == null ? null : _fromRow(row);
    });
  }

  @override
  Future<UserProfile> updateProfile({
    required String userId,
    required String fullName,
    required String username,
    required String phone,
    ProfileAvatarImageDraft? avatarDraft,
    bool removeAvatar = false,
  }) async {
    // Validasi ulang di repository: draft dari UI bukan satu-satunya jalur
    // masuk, dan bucket server tetap batas terakhir.
    if (avatarDraft != null) {
      try {
        ProfileAvatarImageDraft.validated(avatarDraft.bytes);
      } on ProfileAvatarImageValidationException {
        throw const ValidationFailed();
      }
    }

    // Foto lama hanya perlu diketahui bila foto diganti atau dihapus.
    // Tanpa perubahan foto, `avatar_url` tidak ikut dikirim sama sekali
    // sehingga nilai di database dipertahankan persis.
    String? existingAvatarUrl;
    if (avatarDraft != null || removeAvatar) {
      final existing = await _guard(
        () => supabaseClient
            .from('profiles')
            .select('avatar_url')
            .eq('id', userId)
            .maybeSingle(),
      );
      if (existing == null) throw const NotFound();
      existingAvatarUrl = existing['avatar_url'] as String?;
    }

    String? uploadedPath;
    String? finalAvatarUrl;
    if (avatarDraft != null) {
      uploadedPath = profileAvatarImageStoragePath(
        userId,
        avatarDraft.extension,
      );
      final path = uploadedPath;
      await _guard(
        () => supabaseClient.storage
            .from(profileAvatarBucket)
            .uploadBinary(
              path,
              avatarDraft.bytes,
              fileOptions: FileOptions(
                contentType: avatarDraft.contentType,
                upsert: false,
              ),
            ),
      );
      finalAvatarUrl = supabaseClient.storage
          .from(profileAvatarBucket)
          .getPublicUrl(path);
    } else if (removeAvatar) {
      finalAvatarUrl = null;
    }

    late final UserProfile updated;
    try {
      updated = await _guard(() async {
        final values = <String, dynamic>{
          'full_name': fullName.trim(),
          'username': normalizeProfileUsername(username),
          'phone': phone.trim(),
          if (avatarDraft != null || removeAvatar) 'avatar_url': finalAvatarUrl,
        };
        final row = await supabaseClient
            .from('profiles')
            .update(values)
            .eq('id', userId)
            .select(_columns)
            .single();
        return _fromRow(row);
      });
    } catch (_) {
      // Profil gagal disimpan (mis. username sudah dipakai): file baru
      // tidak boleh menjadi orphan dan foto lama tetap menunjuk profil.
      if (uploadedPath != null) {
        await _removeAvatarBestEffort(uploadedPath);
      }
      rethrow;
    }

    // Profil sudah menunjuk foto final. File lama hanya dihapus bila
    // memang milik bucket foto profil di folder pengguna ini; URL
    // eksternal lama tidak pernah disentuh.
    if (avatarDraft != null || removeAvatar) {
      final oldPath = profileAvatarImagePathFromUrl(
        existingAvatarUrl,
        userId: userId,
      );
      if (oldPath != null && oldPath != uploadedPath) {
        await _removeAvatarBestEffort(oldPath);
      }
    }
    return updated;
  }

  Future<void> _removeAvatarBestEffort(String path) async {
    try {
      await supabaseClient.storage.from(profileAvatarBucket).remove([path]);
    } catch (_) {
      // Profil sudah benar atau simpan sudah gagal dengan error aslinya.
      // File sisa menjadi orphan untuk cleanup, bukan menggagalkan
      // operasi pengguna yang sudah selesai.
    }
  }

  @override
  Future<UserProfile> updatePhone({
    required String userId,
    required String phone,
  }) async {
    return _guard(() async {
      final row = await supabaseClient
          .from('profiles')
          .update({'phone': phone.trim()})
          .eq('id', userId)
          .select(_columns)
          .single();
      return _fromRow(row);
    });
  }

  UserProfile _fromRow(Map<String, dynamic> row) {
    return UserProfile(
      id: row['id'] as String,
      role: UserRole.parse(row['role'] as String?),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      fullName: row['full_name'] as String?,
      username: row['username'] as String?,
      phone: row['phone'] as String?,
      avatarUrl: row['avatar_url'] as String?,
    );
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(error);
    } on StorageException catch (error) {
      throw switch (error.statusCode) {
        '400' || '409' || '413' || '415' => const ValidationFailed(),
        '401' => const AuthRequired(),
        '403' => const PermissionDenied(),
        '404' => const NotFound(),
        _ => const NetworkFailure(),
      };
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const NetworkFailure();
    }
  }

  AppFailure _mapPostgrestException(PostgrestException error) {
    return switch (error.code) {
      '23505' => const UsernameTaken(),
      '42501' => const PermissionDenied(),
      'PGRST116' => const NotFound(),
      _ => const UnknownFailure(),
    };
  }
}
