import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Asset konfigurasi dev untuk `flutter run -d <device-id>` tanpa flag.
///
/// File aslinya di-gitignore; yang di-commit hanya `.example.json`. Isinya hanya
/// URL project dan anon key publik, tidak pernah `service_role`.
const devSupabaseConfigAsset = 'assets/config/supabase_dev.json';

/// Konfigurasi Supabase yang sudah diresolusi dari sumbernya.
///
/// Prioritas: `--dart-define` (release/CI), lalu asset dev lokal (debug), lalu
/// konfigurasi kosong yang memunculkan halaman setup.
class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.anonKey});

  /// Konfigurasi kosong; semua variabel dianggap belum diisi.
  const SupabaseConfig.empty() : url = '', anonKey = '';

  /// Nilai dari `--dart-define` saat kompilasi.
  static const defineUrl = String.fromEnvironment('SUPABASE_URL');
  static const defineAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  final String url;
  final String anonKey;

  static SupabaseConfig fromDefine() =>
      const SupabaseConfig(url: defineUrl, anonKey: defineAnonKey);

  bool get isConfigured => url.trim().isNotEmpty && anonKey.trim().isNotEmpty;

  /// Nama variabel yang belum diisi, untuk pesan konfigurasi.
  List<String> get missingVariables => [
    if (url.trim().isEmpty) 'SUPABASE_URL',
    if (anonKey.trim().isEmpty) 'SUPABASE_ANON_KEY',
  ];
}

/// Membaca konfigurasi dev dari asset lokal.
///
/// Asset yang tidak ada, bukan objek JSON, atau berisi nilai kosong dianggap
/// belum dikonfigurasi. Nilai tidak pernah ditulis ke log atau pesan error.
Future<SupabaseConfig> loadDevSupabaseConfig({AssetBundle? bundle}) async {
  try {
    final raw = await (bundle ?? rootBundle).loadString(devSupabaseConfigAsset);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return const SupabaseConfig.empty();
    }
    final url = decoded['SUPABASE_URL'];
    final anonKey = decoded['SUPABASE_ANON_KEY'];
    return SupabaseConfig(
      url: url is String ? url : '',
      anonKey: anonKey is String ? anonKey : '',
    );
  } catch (_) {
    return const SupabaseConfig.empty();
  }
}

/// Meresolusi konfigurasi dari dart-define, lalu asset dev saat debug.
///
/// [defined], [bundle], dan [allowDevAsset] hanya untuk test; pemakaian normal
/// memakai nilai default.
Future<SupabaseConfig> loadSupabaseConfig({
  SupabaseConfig? defined,
  AssetBundle? bundle,
  bool? allowDevAsset,
}) async {
  final fromDefine = defined ?? SupabaseConfig.fromDefine();
  if (fromDefine.isConfigured) {
    return fromDefine;
  }
  if (!(allowDevAsset ?? kDebugMode)) {
    return fromDefine;
  }
  return loadDevSupabaseConfig(bundle: bundle);
}

/// Dilempar saat kunci Supabase belum diisi atau client belum siap.
///
/// Pesannya sengaja menjelaskan cara mengisi konfigurasi agar aplikasi tidak
/// gagal tanpa petunjuk, dan tidak pernah memuat nilai kunci.
class SupabaseConfigurationException implements Exception {
  const SupabaseConfigurationException(this.missingVariables);

  /// Variabel konfigurasi yang kosong.
  final List<String> missingVariables;

  String get message {
    final missing = missingVariables.join(', ');
    return 'Konfigurasi Supabase belum diisi: $missing.\n\n'
        'Untuk dev, salin assets/config/supabase_dev.example.json menjadi '
        'assets/config/supabase_dev.json lalu isi nilainya.\n'
        'Setelah itu jalankan:\n'
        'flutter run -d <device-id>\n\n'
        'Untuk build release/CI, isi lewat --dart-define atau '
        '--dart-define-from-file.\n\n'
        'Jangan memakai service_role di aplikasi.';
  }

  @override
  String toString() => message;
}

SupabaseConfig? _config;
bool _initialized = false;

/// Apakah konfigurasi Supabase sudah berhasil diinisialisasi.
bool get isSupabaseConfigured => _config?.isConfigured ?? false;

/// Menginisialisasi client Supabase sekali per proses.
///
/// Tanpa [config], urutannya: `--dart-define`, asset dev (debug), lalu
/// [SupabaseConfigurationException] bila tetap kosong.
Future<void> initializeSupabase({SupabaseConfig? config}) async {
  final resolved = config ?? await loadSupabaseConfig();
  if (!resolved.isConfigured) {
    throw SupabaseConfigurationException(resolved.missingVariables);
  }
  if (_initialized) {
    return;
  }
  await Supabase.initialize(
    url: resolved.url,
    publishableKey: resolved.anonKey,
  );
  _config = resolved;
  _initialized = true;
}

/// Client Supabase siap pakai untuk repository.
///
/// Hanya boleh dipakai setelah [initializeSupabase] berhasil.
SupabaseClient get supabaseClient {
  final config = _config ?? const SupabaseConfig.empty();
  if (!config.isConfigured) {
    throw SupabaseConfigurationException(config.missingVariables);
  }
  if (!_initialized) {
    throw StateError(
      'Supabase belum diinisialisasi. Panggil initializeSupabase() sebelum '
      'mengakses supabaseClient.',
    );
  }
  return Supabase.instance.client;
}
