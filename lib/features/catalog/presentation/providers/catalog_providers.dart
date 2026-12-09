import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/supabase_catalog_repository.dart';
import '../../domain/repositories/catalog_repository.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => SupabaseCatalogRepository(),
);
