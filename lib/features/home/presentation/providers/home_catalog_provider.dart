import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../catalog/presentation/providers/catalog_providers.dart';
import '../models/home_catalog.dart';

final homeCatalogProvider = FutureProvider.autoDispose<HomeCatalog>((
  ref,
) async {
  final snapshot = await ref.watch(catalogRepositoryProvider).fetchSnapshot();
  return HomeCatalog.fromSnapshot(snapshot);
});
