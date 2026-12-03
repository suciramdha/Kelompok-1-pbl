import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../utils/rupiah.dart';
import 'qris_config.dart';
import 'qris_payload.dart';

/// Penyebab kegagalan pembuatan QRIS dinamis.
enum QrisFailure { config, network, http, api, invalid }

class QrisException implements Exception {
  const QrisException(this.failure, this.message);

  final QrisFailure failure;
  final String message;

  @override
  String toString() => 'QrisException(${failure.name}): $message';
}

/// Hasil QRIS dinamis yang sudah diverifikasi.
class QrisResult {
  const QrisResult({
    required this.payload,
    required this.pngBytes,
    required this.amountRupiah,
    required this.amountLabel,
  });

  /// Payload QRIS dinamis; CRC dan nominal sudah diperiksa.
  final String payload;

  /// Gambar QR dari generator, siap dirender lewat `Image.memory`.
  final Uint8List pngBytes;

  final int amountRupiah;
  final String amountLabel;
}

/// Kontrak generator agar UI bisa diuji tanpa jaringan.
abstract interface class QrisGenerator {
  Future<QrisResult> generate({
    required String staticPayload,
    required int amountRupiah,
  });
}

/// Tanda tangan POST JSON; dapat diganti pada test.
typedef QrisPostJson = Future<String> Function(
  Uri endpoint,
  Map<String, Object?> body,
);

/// Implementasi yang memanggil `POST /api` milik qrisku.my.id.
class QriskuGenerator implements QrisGenerator {
  QriskuGenerator({
    Uri? endpoint,
    QrisPostJson? post,
    this.timeout = const Duration(seconds: 20),
  }) : endpoint = endpoint ?? Uri.parse(QrisConfig.endpoint),
       _post = post ?? _postJson;

  final Uri endpoint;
  final Duration timeout;
  final QrisPostJson _post;

  static const _maxAmount = 999999999999;

  @override
  Future<QrisResult> generate({
    required String staticPayload,
    required int amountRupiah,
  }) async {
    final source = staticPayload;
    if (source.isEmpty) {
      throw const QrisException(
        QrisFailure.config,
        'Payload QRIS statis merchant belum diisi',
      );
    }
    if (amountRupiah <= 0 || amountRupiah > _maxAmount) {
      throw const QrisException(
        QrisFailure.invalid,
        'Nominal pembayaran tidak valid',
      );
    }
    try {
      QrisPayload.validateStatic(source);
    } on QrisFormatException catch (error) {
      throw QrisException(QrisFailure.invalid, error.message);
    }

    final raw = await _request(source, amountRupiah);
    final map = _decodeMap(raw);

    if (map['status'] != 'success') {
      final message = map['message'];
      throw QrisException(
        QrisFailure.api,
        message is String ? message : 'Generator menolak permintaan',
      );
    }

    final data = map['data'];
    final payload = data is Map ? data['qris_string'] : null;
    if (payload is! String || payload.isEmpty) {
      throw const QrisException(
        QrisFailure.invalid,
        'Respons tidak menyertakan payload QRIS untuk diverifikasi',
      );
    }

    final String verified;
    try {
      verified = QrisPayload.ensureDynamic(payload);
      QrisPayload.assertMatches(
        source: source,
        generated: verified,
        amountRupiah: amountRupiah,
      );
    } on QrisFormatException catch (error) {
      throw QrisException(
        QrisFailure.invalid,
        'QRIS dari generator tidak lolos verifikasi: ${error.message}',
      );
    }

    final encoded = map['qris_base64'];
    if (encoded is! String || encoded.isEmpty) {
      throw const QrisException(QrisFailure.api, 'Gambar QR tidak ada');
    }
    final Uint8List bytes;
    try {
      bytes = base64Decode(encoded);
    } on FormatException {
      throw const QrisException(QrisFailure.api, 'Gambar QR tidak valid');
    }
    if (!_isPng(bytes)) {
      throw const QrisException(QrisFailure.api, 'Gambar QR bukan PNG');
    }

    return QrisResult(
      payload: verified,
      pngBytes: bytes,
      amountRupiah: amountRupiah,
      amountLabel: formatRupiah(amountRupiah),
    );
  }

  Future<String> _request(String source, int amountRupiah) async {
    try {
      return await _post(endpoint, {
        'amount': '$amountRupiah',
        'qris_statis': source,
      }).timeout(timeout);
    } on QrisException {
      rethrow;
    } on TimeoutException {
      throw const QrisException(
        QrisFailure.network,
        'Generator tidak merespons. Coba lagi.',
      );
    } on SocketException {
      throw const QrisException(
        QrisFailure.network,
        'Tidak ada koneksi internet',
      );
    } on HttpException catch (error) {
      throw QrisException(QrisFailure.http, error.message);
    } on FormatException {
      throw const QrisException(QrisFailure.api, 'Respons generator rusak');
    }
  }

  static Map<String, dynamic> _decodeMap(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const QrisException(QrisFailure.api, 'Respons generator rusak');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const QrisException(QrisFailure.api, 'Respons generator rusak');
    }
    return decoded;
  }

  static Future<String> _postJson(
    Uri endpoint,
    Map<String, Object?> body,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.postUrl(endpoint);
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.write(jsonEncode(body));

      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      if (response.statusCode != HttpStatus.ok) {
        throw QrisException(
          QrisFailure.http,
          'Server membalas ${response.statusCode}',
        );
      }
      return text;
    } finally {
      client.close(force: true);
    }
  }

  static bool _isPng(Uint8List bytes) {
    const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    if (bytes.length < signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }
    return true;
  }
}
