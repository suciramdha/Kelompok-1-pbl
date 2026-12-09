import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../domain/entities/saved_address.dart';
import '../../domain/repositories/address_repository.dart';

class SupabaseAddressRepository implements AddressRepository {
  static const _columns =
      'id, label, recipient_name, phone, address_line, detail, note, '
      'latitude, longitude, is_primary';

  @override
  Future<List<SavedAddress>> fetchAddresses() {
    return _guard(() async {
      _requireUserId();
      final rows = await supabaseClient
          .from('addresses')
          .select(_columns)
          .order('created_at');
      return [for (final row in rows) _fromRow(row)];
    });
  }

  @override
  Future<SavedAddress> createAddress(SavedAddress address) {
    return _guard(() async {
      final userId = _requireUserId();
      final row = await supabaseClient
          .from('addresses')
          .insert({'user_id': userId, ..._toRow(address)})
          .select(_columns)
          .single();
      return _fromRow(row);
    });
  }

  @override
  Future<SavedAddress> updateAddress(SavedAddress address) {
    return _guard(() async {
      final userId = _requireUserId();
      var payload = address;

      if (!address.isPrimary) {
        final rows = await supabaseClient
            .from('addresses')
            .select('id, is_primary')
            .eq('user_id', userId);
        final wasPrimary = rows.any(
          (row) => row['id'] == address.id && row['is_primary'] == true,
        );
        if (wasPrimary) {
          final replacement = rows.where((row) => row['id'] != address.id);
          if (replacement.isEmpty) {
            payload = address.copyWith(isPrimary: true);
          } else {
            await supabaseClient
                .from('addresses')
                .update({'is_primary': true})
                .eq('id', replacement.first['id'] as String)
                .eq('user_id', userId);
          }
        }
      }

      final row = await supabaseClient
          .from('addresses')
          .update(_toRow(payload))
          .eq('id', address.id)
          .eq('user_id', userId)
          .select(_columns)
          .single();
      return _fromRow(row);
    });
  }

  @override
  Future<void> deleteAddress(String id) {
    return _guard(() async {
      final userId = _requireUserId();
      final rows = await supabaseClient
          .from('addresses')
          .delete()
          .eq('id', id)
          .eq('user_id', userId)
          .select('id');
      if (rows.isEmpty) throw const NotFound();
    });
  }

  @override
  Future<void> setPrimary(String id) {
    return _guard(() async {
      final userId = _requireUserId();
      final row = await supabaseClient
          .from('addresses')
          .update({'is_primary': true})
          .eq('id', id)
          .eq('user_id', userId)
          .select('id')
          .maybeSingle();
      if (row == null) throw const NotFound();
    });
  }

  Map<String, dynamic> _toRow(SavedAddress address) {
    return {
      'label': address.label.trim(),
      'recipient_name': address.recipientName.trim(),
      'phone': _nullIfEmpty(address.phone),
      'address_line': address.addressLine.trim(),
      'detail': _nullIfEmpty(address.detail),
      'note': _nullIfEmpty(address.note),
      'latitude': address.latitude,
      'longitude': address.longitude,
      'is_primary': address.isPrimary,
    };
  }

  SavedAddress _fromRow(Map<String, dynamic> row) {
    return SavedAddress(
      id: row['id'] as String,
      label: row['label'] as String? ?? '',
      recipientName: row['recipient_name'] as String? ?? '',
      phone: row['phone'] as String? ?? '',
      addressLine: row['address_line'] as String? ?? '',
      detail: row['detail'] as String? ?? '',
      note: row['note'] as String? ?? '',
      latitude: (row['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (row['longitude'] as num?)?.toDouble() ?? 0,
      isPrimary: row['is_primary'] as bool? ?? false,
    );
  }

  String? _nullIfEmpty(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  String _requireUserId() {
    final user = supabaseClient.auth.currentUser;
    if (user == null) throw const AuthRequired();
    return user.id;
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
      '42501' => const PermissionDenied(),
      '23503' || '23505' || '23514' || 'P0001' => const ValidationFailed(),
      'PGRST116' => const NotFound(),
      _ => const UnknownFailure(),
    };
  }
}
