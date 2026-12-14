import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/supabase/supabase_client.dart';

class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this._assets);

  final Map<String, String> _assets;

  @override
  Future<ByteData> load(String key) async {
    final value = _assets[key];
    if (value == null) {
      throw FlutterError('Asset tidak ditemukan: $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(value)));
  }
}

void main() {
  const configured = SupabaseConfig(
    url: 'https://contoh.supabase.co',
    anonKey: 'anon-key-contoh',
  );

  group('SupabaseConfig', () {
    test('kosong menandai kedua variabel hilang', () {
      const config = SupabaseConfig.empty();

      expect(config.isConfigured, isFalse);
      expect(
        config.missingVariables,
        containsAll(<String>['SUPABASE_URL', 'SUPABASE_ANON_KEY']),
      );
    });

    test('lengkap dianggap siap', () {
      expect(configured.isConfigured, isTrue);
      expect(configured.missingVariables, isEmpty);
    });
  });

  group('loadSupabaseConfig', () {
    test('dart-define menang atas asset dev', () async {
      final config = await loadSupabaseConfig(
        defined: configured,
        bundle: _FakeAssetBundle({
          devSupabaseConfigAsset: jsonEncode({
            'SUPABASE_URL': 'https://asset.supabase.co',
            'SUPABASE_ANON_KEY': 'anon-asset',
          }),
        }),
        allowDevAsset: true,
      );

      expect(config.url, configured.url);
      expect(config.anonKey, configured.anonKey);
    });

    test('asset dev dipakai saat dart-define kosong dan debug', () async {
      final config = await loadSupabaseConfig(
        defined: const SupabaseConfig.empty(),
        bundle: _FakeAssetBundle({
          devSupabaseConfigAsset: jsonEncode({
            'SUPABASE_URL': 'https://asset.supabase.co',
            'SUPABASE_ANON_KEY': 'anon-asset',
          }),
        }),
        allowDevAsset: true,
      );

      expect(config.url, 'https://asset.supabase.co');
      expect(config.anonKey, 'anon-asset');
    });

    test('asset tidak dibaca saat bukan debug', () async {
      final config = await loadSupabaseConfig(
        defined: const SupabaseConfig.empty(),
        bundle: _FakeAssetBundle({
          devSupabaseConfigAsset: jsonEncode({
            'SUPABASE_URL': 'https://asset.supabase.co',
            'SUPABASE_ANON_KEY': 'anon-asset',
          }),
        }),
        allowDevAsset: false,
      );

      expect(config.isConfigured, isFalse);
    });

    test('asset tidak ada atau JSON rusak dianggap kosong', () async {
      final missing = await loadSupabaseConfig(
        defined: const SupabaseConfig.empty(),
        bundle: _FakeAssetBundle(const {}),
        allowDevAsset: true,
      );
      final broken = await loadSupabaseConfig(
        defined: const SupabaseConfig.empty(),
        bundle: _FakeAssetBundle({devSupabaseConfigAsset: 'bukan json'}),
        allowDevAsset: true,
      );

      expect(missing.isConfigured, isFalse);
      expect(broken.isConfigured, isFalse);
    });
  });

  group('SupabaseConfigurationException', () {
    test('memuat variabel dan cara dev tanpa membocorkan nilai', () {
      final exception = SupabaseConfigurationException(
        const SupabaseConfig.empty().missingVariables,
      );

      expect(exception.message, contains('SUPABASE_URL'));
      expect(exception.message, contains('SUPABASE_ANON_KEY'));
      expect(exception.message, contains('--dart-define'));
      expect(exception.message, contains('flutter run -d <device-id>'));
      expect(exception.message, contains('service_role'));
      expect(exception.toString(), exception.message);
    });
  });

  group('initializeSupabase', () {
    test('melempar exception konfigurasi alih-alih crash', () async {
      await expectLater(
        initializeSupabase(config: const SupabaseConfig.empty()),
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
