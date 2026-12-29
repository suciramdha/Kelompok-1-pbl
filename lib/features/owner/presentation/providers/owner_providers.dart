import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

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

typedef OwnerMenuImagePicker = Future<OwnerMenuImageDraft?> Function(
  OwnerMenuImageSource source,
);

/// Pemilih foto menu owner.
///
/// Android menawarkan galeri dan kamera; web memakai pemilih file yang
/// sama dengan galeri dan membaca bytes, bukan path. Resize sisi terpanjang
/// maksimum 1600 px dan kualitas 82 dilakukan picker sebelum validasi
/// magic bytes dan ukuran di [OwnerMenuImageDraft.validated].
final ownerMenuImagePickerProvider = Provider<OwnerMenuImagePicker>((ref) {
  final picker = ImagePicker();
  return (source) async {
    final resolved = resolveOwnerMenuImageSource(source, isWeb: kIsWeb);
    try {
      final picked = await picker.pickImage(
        source: switch (resolved) {
          OwnerMenuImageSource.gallery => ImageSource.gallery,
          OwnerMenuImageSource.camera => ImageSource.camera,
        },
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
      );
      if (picked == null) return null;
      return OwnerMenuImageDraft.validated(await picked.readAsBytes());
    } on MissingPluginException {
      // Sesi web yang dimulai sebelum dependency picker ditambah hanya
      // di-hot-reload tidak memuat registrasi plugin web. Restart server
      // development dan muat ulang halaman agar picker terdaftar.
      throw const OwnerMenuImagePickerException(
        'Pemilih foto belum tersedia di sesi ini. '
        'Muat ulang halaman lalu coba lagi.',
      );
    } on PlatformException {
      throw const OwnerMenuImagePickerException(
        'Pemilih foto tidak dapat dibuka. Coba lagi.',
      );
    }
  };
});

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
    OwnerMenuImageValidationException(:final message) => message,
    OwnerMenuImagePickerException(:final message) => message,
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
