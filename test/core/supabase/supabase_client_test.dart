import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/supabase/supabase_client.dart';

void main() {
  // Test berjalan tanpa --dart-define, jadi konfigurasi selalu kosong.
  group('SupabaseConfig tanpa --dart-define', () {
    test('menandai konfigurasi belum lengkap', () {
      expect(SupabaseConfig.isConfigured, isFalse);
    });

    test('menyebut kedua variabel yang hilang', () {
      expect(
        SupabaseConfig.missingVariables,
        containsAll(<String>['SUPABASE_URL', 'SUPABASE_ANON_KEY']),
      );
    });
  });

  group('SupabaseConfigurationException', () {
    test('memuat nama variabel dan contoh perintah, tanpa nilai kunci', () {
      final exception = SupabaseConfigurationException(
        SupabaseConfig.missingVariables,
      );

      expect(exception.message, contains('SUPABASE_URL'));
      expect(exception.message, contains('SUPABASE_ANON_KEY'));
      expect(exception.message, contains('--dart-define'));
      expect(exception.message, contains('service_role'));
      expect(exception.toString(), exception.message);
    });
  });

  group('initializeSupabase', () {
    test('melempar exception konfigurasi alih-alih crash', () async {
      await expectLater(
        initializeSupabase(),
        throwsA(isA<SupabaseConfigurationException>()),
      );
    });
  });

  group('supabaseClient', () {
    test('melempar exception konfigurasi saat kunci kosong', () {
      expect(
        () => supabaseClient,
        throwsA(isA<SupabaseConfigurationException>()),
      );
    });
  });
}
