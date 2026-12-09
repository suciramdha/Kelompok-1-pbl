import 'package:supabase_flutter/supabase_flutter.dart';

/// Konfigurasi Supabase dari `--dart-define`.
///
/// Nilai tidak ditulis di kode, repo, atau log. `SUPABASE_ANON_KEY` memang
/// publik; keamanan data bergantung pada RLS, bukan kerahasiaan kunci.
/// `service_role` tidak pernah dipakai di aplikasi.
abstract final class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      url.trim().isNotEmpty && anonKey.trim().isNotEmpty;

  /// Nama variabel yang belum diisi, untuk pesan konfigurasi.
  static List<String> get missingVariables => [
    if (url.trim().isEmpty) 'SUPABASE_URL',
    if (anonKey.trim().isEmpty) 'SUPABASE_ANON_KEY',
  ];
}

/// Dilempar saat kunci Supabase belum diisi atau client belum siap.
///
/// Pesannya sengaja menjelaskan cara mengisi konfigurasi agar aplikasi tidak
/// gagal tanpa petunjuk, dan tidak pernah memuat nilai kunci.
class SupabaseConfigurationException implements Exception {
  const SupabaseConfigurationException(this.missingVariables);

  /// Variabel `--dart-define` yang kosong.
  final List<String> missingVariables;

  String get message {
    final missing = missingVariables.join(', ');
    return 'Konfigurasi Supabase belum diisi: $missing.\n\n'
        'Jalankan aplikasi dengan nilai dari project dev:\n'
        'flutter run \\\n'
        '  --dart-define=SUPABASE_URL=<url-project-dev> \\\n'
        '  --dart-define=SUPABASE_ANON_KEY=<anon-key-project-dev>\n\n'
        'Jangan memakai service_role di aplikasi.';
  }

  @override
  String toString() => message;
}

bool _initialized = false;

/// Menginisialisasi client Supabase sekali per proses.
///
/// Melempar [SupabaseConfigurationException] bila `SUPABASE_URL` atau
/// `SUPABASE_ANON_KEY` kosong, sehingga pemanggil bisa menampilkan pesan
/// konfigurasi alih-alih crash tanpa penjelasan.
Future<void> initializeSupabase() async {
  if (!SupabaseConfig.isConfigured) {
    throw SupabaseConfigurationException(SupabaseConfig.missingVariables);
  }
  if (_initialized) {
    return;
  }
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
  );
  _initialized = true;
}

/// Client Supabase siap pakai untuk repository.
///
/// Hanya boleh dipakai setelah [initializeSupabase] berhasil.
SupabaseClient get supabaseClient {
  if (!SupabaseConfig.isConfigured) {
    throw SupabaseConfigurationException(SupabaseConfig.missingVariables);
  }
  if (!_initialized) {
    throw StateError(
      'Supabase belum diinisialisasi. Panggil initializeSupabase() sebelum '
      'mengakses supabaseClient.',
    );
  }
  return Supabase.instance.client;
}
