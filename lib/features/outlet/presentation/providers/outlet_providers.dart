import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/supabase_outlet_repository.dart';
import '../../domain/entities/outlet_hours.dart';
import '../../domain/repositories/outlet_repository.dart';

final outletRepositoryProvider = Provider<OutletRepository>(
  (ref) => SupabaseOutletRepository(),
);

/// Jeda polling status outlet saat Beranda/kasir/checkout tampil.
///
/// 30 detik cukup cepat untuk perubahan Tutup sementara tanpa membebani
/// RPC `outlet_status`; gerbang checkout tetap divalidasi server.
const outletStatusPollInterval = Duration(seconds: 30);

/// Status outlet yang menyegarkan dirinya sendiri selama ada pendengar.
///
/// Kegagalan refresh sesudah status pertama berhasil tidak mengosongkan
/// tampilan: status terakhir dipertahankan dan dicoba lagi pada interval
/// berikutnya. Stream berhenti saat provider autoDispose tidak lagi
/// didengarkan, jadi tidak ada timer yang bocor.
Stream<OutletStatus> outletStatusStream(
  OutletRepository repository, {
  Duration interval = outletStatusPollInterval,
}) async* {
  var status = await repository.fetchStatus();
  yield status;
  while (true) {
    await Future<void>.delayed(interval);
    try {
      status = await repository.fetchStatus();
    } catch (_) {
      // Pertahankan status terakhir; jangan berkedip ke loading/error
      // hanya karena satu refresh gagal.
      continue;
    }
    yield status;
  }
}

final outletStatusProvider = StreamProvider.autoDispose<OutletStatus>((ref) {
  return outletStatusStream(ref.watch(outletRepositoryProvider));
});
