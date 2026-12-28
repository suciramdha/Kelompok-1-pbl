import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../home/presentation/providers/home_catalog_provider.dart';
import '../../../kasir/presentation/providers/kasir_providers.dart';
import '../../../orders/domain/entities/placed_order.dart';
import '../../data/repositories/supabase_owner_repository.dart';
import '../../domain/entities/owner_models.dart';
import '../../domain/repositories/owner_repository.dart';

final ownerRepositoryProvider = Provider<OwnerRepository>(
  (ref) => SupabaseOwnerRepository(),
);

final ownerSnapshotProvider = FutureProvider.autoDispose<OwnerSnapshot>((ref) {
  return ref.watch(ownerRepositoryProvider).fetchSnapshot();
});

final ownerOrdersProvider = StreamProvider.autoDispose<List<PlacedOrder>>((
  ref,
) {
  return ref.watch(kasirRepositoryProvider).watchOrders();
});

String ownerFailureMessage(Object error) {
  return switch (error) {
    ConcurrentDataConflict() =>
      'Data berubah bersamaan. Muat ulang lalu coba simpan lagi.',
    OwnerPartialSaveFailure() =>
      'Menu sudah tersimpan, tetapi pilihan grup/opsi belum semuanya '
          'tersimpan. Tekan Simpan lagi untuk menyelesaikan.',
    ValidationFailed() =>
      'Data belum memenuhi aturan. Periksa isian lalu coba lagi.',
    PermissionDenied() =>
      'Akun ini tidak memiliki izin owner untuk aksi tersebut.',
    AuthRequired() => 'Sesi berakhir. Masuk kembali untuk melanjutkan.',
    NotFound() => 'Data tidak ditemukan. Muat ulang halaman.',
    NetworkFailure() =>
      'Tidak dapat terhubung. Periksa internet lalu coba lagi.',
    _ => 'Terjadi kesalahan. Coba lagi.',
  };
}

void invalidateOwnerData(WidgetRef ref) {
  ref.invalidate(ownerSnapshotProvider);
  ref.invalidate(homeCatalogProvider);
}

void refreshOwnerData(WidgetRef ref) {
  ref.invalidate(ownerSnapshotProvider);
  ref.invalidate(ownerOrdersProvider);
  ref.invalidate(kasirDashboardProvider);
  ref.invalidate(homeCatalogProvider);
}
