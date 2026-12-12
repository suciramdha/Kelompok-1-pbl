import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../../auth/domain/entities/user_role.dart';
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
    String? avatarUrl,
  }) async {
    return _guard(() async {
      final row = await supabaseClient
          .from('profiles')
          .update({
            'full_name': fullName.trim(),
            'username': username.trim(),
            'phone': phone.trim(),
            'avatar_url': _nullIfEmpty(avatarUrl),
          })
          .eq('id', userId)
          .select(_columns)
          .single();
      return _fromRow(row);
    });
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

  String? _nullIfEmpty(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(error);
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
