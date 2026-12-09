import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../catalog/domain/entities/menu_detail.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';
import '../models/customize_model.dart';
import '../models/menu_detail_model.dart';

/// Detail katalog mentah (domain) untuk satu menu.
final catalogMenuDetailProvider = FutureProvider.autoDispose
    .family<MenuDetail?, String>((ref, slug) {
      return ref.watch(catalogRepositoryProvider).fetchMenuBySlug(slug);
    });

/// Model layar Detail Menu.
final menuDetailProvider = FutureProvider.autoDispose
    .family<MenuDetailModel?, String>((ref, slug) async {
      final detail = await ref.watch(catalogMenuDetailProvider(slug).future);
      return detail == null ? null : MenuDetailModel.fromCatalog(detail);
    });

/// Model layar Kustomisasi; `null` bila menu tidak bisa dikustomisasi.
final customizeModelProvider = Provider.autoDispose
    .family<CustomizeModel?, String>((ref, slug) {
      final detail = ref.watch(catalogMenuDetailProvider(slug)).value;
      return detail == null ? null : CustomizeModel.fromCatalog(detail);
    });
