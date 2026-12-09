import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/qris/local_qris_generator.dart';
import '../../../../core/qris/qris_generator.dart';

/// Generator QRIS dinamis: layanan eksternal lebih dulu, lokal sebagai
/// fallback bila layanan itu tidak bisa dihubungi atau membalas error.
///
/// Di-override dengan fake pada widget test agar layar bisa diuji tanpa
/// jaringan.
final qrisGeneratorProvider = Provider<QrisGenerator>(
  (ref) => FallbackQrisGenerator(QriskuGenerator(), const LocalQrisGenerator()),
);

/// Permintaan QR untuk satu nominal dari payload statis outlet.
typedef QrisRequest = ({String staticPayload, int amountRupiah});

/// QR dinamis untuk nominal pesanan dari payload statis `outlets`.
///
/// Error generator dibiarkan sebagai `QrisException` agar layar bisa memetakan
/// penyebabnya menjadi pesan yang jujur. Retry otomatis Riverpod dimatikan
/// supaya pemuatan ulang hanya terjadi saat pengguna menekan `Coba Lagi`.
final qrisResultProvider = FutureProvider.autoDispose
    .family<QrisResult, QrisRequest>((ref, request) {
      final generator = ref.watch(qrisGeneratorProvider);
      return generator.generate(
        staticPayload: request.staticPayload,
        amountRupiah: request.amountRupiah,
      );
    }, retry: (retryCount, error) => null);
