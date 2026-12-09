import 'dart:typed_data';

import 'package:qr_flutter/qr_flutter.dart';

import '../utils/rupiah.dart';
import 'qris_generator.dart';
import 'qris_payload.dart';

/// Generator lokal: payload dinamis dibuat dari payload statis merchant
/// (`QrisPayload.withAmount`) lalu dirender menjadi PNG di perangkat.
///
/// Ini jalur fallback bila layanan generator eksternal tidak tersedia.
class LocalQrisGenerator implements QrisGenerator {
  const LocalQrisGenerator({this.size = 512});

  /// Sisi gambar PNG dalam piksel.
  final double size;

  @override
  Future<QrisResult> generate({
    required String staticPayload,
    required int amountRupiah,
  }) async {
    if (staticPayload.isEmpty) {
      throw const QrisException(
        QrisFailure.config,
        'Payload QRIS statis merchant belum diisi',
      );
    }
    if (amountRupiah <= 0) {
      throw const QrisException(
        QrisFailure.invalid,
        'Nominal pembayaran tidak valid',
      );
    }

    final String payload;
    try {
      payload = QrisPayload.withAmount(staticPayload, amountRupiah);
      QrisPayload.assertMatches(
        source: staticPayload,
        generated: payload,
        amountRupiah: amountRupiah,
      );
    } on QrisFormatException catch (error) {
      throw QrisException(QrisFailure.invalid, error.message);
    }

    final ByteData? data;
    try {
      data = await QrPainter(
        data: payload,
        version: QrVersions.auto,
        gapless: true,
      ).toImageData(size);
    } catch (_) {
      throw const QrisException(
        QrisFailure.api,
        'Gambar QRIS lokal gagal dibuat',
      );
    }
    final bytes = data?.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    if (bytes == null || bytes.isEmpty) {
      throw const QrisException(
        QrisFailure.api,
        'Gambar QRIS lokal gagal dibuat',
      );
    }

    return QrisResult(
      payload: payload,
      pngBytes: bytes,
      amountRupiah: amountRupiah,
      amountLabel: formatRupiah(amountRupiah),
    );
  }
}

/// Mencoba [primary] lebih dulu, lalu [fallback] bila primary gagal.
///
/// Bila keduanya gagal, error primary yang dilempar agar pesan di layar
/// tetap menjelaskan penyebab dari layanan utama.
class FallbackQrisGenerator implements QrisGenerator {
  const FallbackQrisGenerator(this.primary, this.fallback);

  final QrisGenerator primary;
  final QrisGenerator fallback;

  @override
  Future<QrisResult> generate({
    required String staticPayload,
    required int amountRupiah,
  }) async {
    final QrisException primaryError;
    try {
      return await primary.generate(
        staticPayload: staticPayload,
        amountRupiah: amountRupiah,
      );
    } on QrisException catch (error) {
      primaryError = error;
    }

    try {
      return await fallback.generate(
        staticPayload: staticPayload,
        amountRupiah: amountRupiah,
      );
    } catch (_) {
      throw primaryError;
    }
  }
}
