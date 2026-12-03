import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/qris/qris_config.dart';
import '../../../../core/qris/qris_generator.dart';

/// Generator QRIS dinamis.
///
/// Di-override dengan fake pada widget test agar layar bisa diuji tanpa
/// jaringan.
final qrisGeneratorProvider = Provider<QrisGenerator>(
  (ref) => QriskuGenerator(),
);

/// QR dinamis untuk nominal keranjang.
///
/// Error generator dibiarkan sebagai `QrisException` agar layar bisa memetakan
/// penyebabnya menjadi pesan yang jujur. Retry otomatis Riverpod dimatikan
/// supaya pemuatan ulang hanya terjadi saat pengguna menekan `Coba Lagi`.
final qrisResultProvider = FutureProvider.autoDispose.family<QrisResult, int>((
  ref,
  amount,
) {
  final generator = ref.watch(qrisGeneratorProvider);
  return generator.generate(
    staticPayload: QrisConfig.merchantStaticPayload,
    amountRupiah: amount,
  );
}, retry: (retryCount, error) => null);
