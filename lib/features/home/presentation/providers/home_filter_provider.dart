import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dish_model.dart';

class HomeFilterNotifier extends Notifier<HomeCategory> {
  @override
  HomeCategory build() => HomeCategory.all;

  void select(HomeCategory category) => state = category;
}

final homeFilterProvider = NotifierProvider<HomeFilterNotifier, HomeCategory>(
  HomeFilterNotifier.new,
);
