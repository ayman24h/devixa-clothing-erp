import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../../../shared/utils/debouncer.dart';
import '../../../products/presentation/providers/products_providers.dart';
import '../../data/repository_impl/serials_repository_impl.dart';
import '../../domain/entities/serial.dart';
import '../../domain/repositories/serials_repository.dart';

final serialsRepositoryProvider = Provider<SerialsRepository>((ref) {
  return SerialsRepositoryImpl(sl<AppDatabase>());
});

class SerialsFilter {
  const SerialsFilter({this.search = '', this.status, this.productId});
  final String search;
  final String? status;
  final int? productId;
  SerialsFilter copyWith(
          {String? search,
          String? status,
          int? productId,
          bool clearStatus = false,
          bool clearProduct = false}) =>
      SerialsFilter(
        search: search ?? this.search,
        status: clearStatus ? null : (status ?? this.status),
        productId: clearProduct ? null : (productId ?? this.productId),
      );
}

class SerialsFilterNotifier extends Notifier<SerialsFilter> {
  final Debouncer _debouncer = Debouncer(milliseconds: 300);

  @override
  SerialsFilter build() {
    ref.onDispose(_debouncer.dispose);
    return const SerialsFilter();
  }

  void setSearch(String v) {
    _debouncer.run(() {
      state = state.copyWith(search: v);
    });
  }

  void setStatus(String? v) => state =
      v == null ? state.copyWith(clearStatus: true) : state.copyWith(status: v);
  void setProduct(int? v) => state = v == null
      ? state.copyWith(clearProduct: true)
      : state.copyWith(productId: v);
}

final serialsFilterProvider =
    NotifierProvider<SerialsFilterNotifier, SerialsFilter>(
        SerialsFilterNotifier.new);

final serialsListProvider =
    FutureProvider.autoDispose<List<SerialEntry>>((ref) async {
  final repo = ref.watch(serialsRepositoryProvider);
  final f = ref.watch(serialsFilterProvider);
  final res = await repo.getSerials(
      search: f.search, status: f.status, productId: f.productId);
  return res.when(success: (l) => l, failure: (e) => throw Exception(e.message));
});

final serialStatusCountsProvider =
    FutureProvider.autoDispose<Map<String, int>>((ref) async {
  return ref.watch(serialsRepositoryProvider).statusCounts();
});

/// قائمة المنتجات (للقوائم المنسدلة في شاشات السيريالات).
final serialsProductsProvider = FutureProvider.autoDispose((ref) async {
  final res = await ref.watch(productsRepositoryProvider).getProducts();
  return res.when(success: (l) => l, failure: (e) => throw Exception(e.message));
});
