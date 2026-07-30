import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/inventory_repository_impl.dart';
import '../../domain/entities/inventory.dart';
import '../../domain/repositories/inventory_repository.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepositoryImpl(sl<AppDatabase>());
});

class InventoryFilter {
  const InventoryFilter({this.search = '', this.onlyLow = false});
  final String search;
  final bool onlyLow;
  InventoryFilter copyWith({String? search, bool? onlyLow}) => InventoryFilter(
      search: search ?? this.search, onlyLow: onlyLow ?? this.onlyLow);
}

class InventoryFilterNotifier extends Notifier<InventoryFilter> {
  @override
  InventoryFilter build() => const InventoryFilter();
  void setSearch(String v) => state = state.copyWith(search: v);
  void toggleLow() => state = state.copyWith(onlyLow: !state.onlyLow);
}

final inventoryFilterProvider =
    NotifierProvider<InventoryFilterNotifier, InventoryFilter>(
        InventoryFilterNotifier.new);

final stockOverviewProvider =
    FutureProvider.autoDispose<List<StockOverview>>((ref) async {
  final repo = ref.watch(inventoryRepositoryProvider);
  final f = ref.watch(inventoryFilterProvider);
  final res = await repo.getOverview(search: f.search, onlyLow: f.onlyLow);
  return res.when(success: (l) => l, failure: (e) => throw Exception(e.message));
});

final movementsSearchProvider = NotifierProvider<_MovSearch, String>(_MovSearch.new);

class _MovSearch extends Notifier<String> {
  @override
  String build() => '';
  void set(String v) => state = v;
}

final stockMovementsProvider =
    FutureProvider.autoDispose<List<MovementEntry>>((ref) async {
  final repo = ref.watch(inventoryRepositoryProvider);
  final search = ref.watch(movementsSearchProvider);
  final res = await repo.getMovements(search: search);
  return res.when(success: (l) => l, failure: (e) => throw Exception(e.message));
});
