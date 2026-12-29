import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../domain/entities/outlet_hours.dart';
import '../../domain/repositories/outlet_repository.dart';

class SupabaseOutletRepository implements OutletRepository {
  @override
  Future<OutletStatus> fetchStatus() async {
    try {
      final result = await supabaseClient.rpc('outlet_status');
      if (result is! List || result.length != 1 || result.single is! Map) {
        throw const UnknownFailure();
      }
      return outletStatusFromRow(
        (result.single as Map).cast<String, dynamic>(),
      );
    } on AppFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw switch (error.code) {
        '42501' => const PermissionDenied(),
        'PGRST202' || '42883' => const BackendUnavailable(),
        _ => const UnknownFailure(),
      };
    } catch (_) {
      throw const NetworkFailure();
    }
  }
}

/// Petakan satu baris RPC `outlet_status` ke domain.
OutletStatus outletStatusFromRow(Map<String, dynamic> row) {
  final opening = OutletClockTime.tryParse('${row['opening_time']}');
  final closing = OutletClockTime.tryParse('${row['closing_time']}');
  final serverNow = DateTime.tryParse('${row['server_now']}');
  if (opening == null || closing == null || serverNow == null) {
    throw const UnknownFailure();
  }
  return OutletStatus(
    hours: OutletHours(
      openingTime: opening,
      closingTime: closing,
      temporarilyClosed: row['temporarily_closed'] == true,
      timezone: row['timezone'] as String? ?? 'Asia/Jakarta',
    ),
    isOpen: row['is_open'] == true,
    serverNow: serverNow.toUtc(),
    nextChangeAt: DateTime.tryParse('${row['next_change_at']}')?.toUtc(),
  );
}
