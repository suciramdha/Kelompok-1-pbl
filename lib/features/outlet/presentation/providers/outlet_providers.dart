import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/supabase_outlet_repository.dart';
import '../../domain/entities/outlet_hours.dart';
import '../../domain/repositories/outlet_repository.dart';

final outletRepositoryProvider = Provider<OutletRepository>(
  (ref) => SupabaseOutletRepository(),
);

final outletStatusProvider = FutureProvider.autoDispose<OutletStatus>((ref) {
  return ref.watch(outletRepositoryProvider).fetchStatus();
});
