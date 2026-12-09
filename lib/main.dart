import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/supabase/supabase_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SupabaseConfigurationException? setupFailure;
  try {
    await initializeSupabase();
  } on SupabaseConfigurationException catch (error) {
    setupFailure = error;
  }

  runApp(ProviderScope(child: LokuakApp(setupFailure: setupFailure)));
}
