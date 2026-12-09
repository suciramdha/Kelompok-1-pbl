import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Memuat font aplikasi agar lebar teks di widget test menyerupai device
/// (font bawaan test, Ahem, jauh lebih lebar dan memicu overflow palsu).
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const paths = [
    'assets/fonts/plus_jakarta_sans/PlusJakartaSans-Regular.ttf',
    'assets/fonts/plus_jakarta_sans/PlusJakartaSans-SemiBold.ttf',
    'assets/fonts/plus_jakarta_sans/PlusJakartaSans-Bold.ttf',
  ];
  final loader = FontLoader('PlusJakartaSans');
  for (final path in paths) {
    loader.addFont(rootBundle.load(path));
  }
  await loader.load();
}
