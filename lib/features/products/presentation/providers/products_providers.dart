import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../../../shared/utils/debouncer.dart';
import '../../data/repository_impl/products_repository_impl.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/products_repository.dart';

final productsRepositoryProvider = Provider<ProductsRepository>((ref) {
  return ProductsRepositoryImpl(sl<AppDatabase>());
});

class ProductsFilter {
  const ProductsFilter({this.search = '', this.categoryId});
  final String search;
  final int? categoryId;
  ProductsFilter copyWith({
    String? search,
    int? categoryId,
    bool clearCat = false,
  }) => ProductsFilter(
    search: search ?? this.search,
    categoryId: clearCat ? null : (categoryId ?? this.categoryId),
  );
}

class ProductsFilterNotifier extends Notifier<ProductsFilter> {
  final Debouncer _debouncer = Debouncer(milliseconds: 300);

  @override
  ProductsFilter build() {
    ref.onDispose(_debouncer.dispose);
    return const ProductsFilter();
  }

  void setSearch(String v) {
    _debouncer.run(() {
      state = state.copyWith(search: v);
    });
  }

  void setCategory(int? id) => state = id == null
      ? state.copyWith(clearCat: true)
      : state.copyWith(categoryId: id);
}

final productsFilterProvider =
    NotifierProvider<ProductsFilterNotifier, ProductsFilter>(
      ProductsFilterNotifier.new,
    );

final productsListProvider = FutureProvider.autoDispose<List<ProductListEntry>>(
  (ref) async {
    final repo = ref.watch(productsRepositoryProvider);
    final filter = ref.watch(productsFilterProvider);
    final res = await repo.getProducts(
      search: filter.search,
      categoryId: filter.categoryId,
    );
    return res.when(
      success: (l) => l,
      failure: (f) => throw Exception(f.message),
    );
  },
);

final categoriesProvider = FutureProvider.autoDispose<List<Lookup>>((
  ref,
) async {
  return ref.watch(productsRepositoryProvider).getCategories();
});

final brandsProvider = FutureProvider.autoDispose<List<Lookup>>((ref) async {
  return ref.watch(productsRepositoryProvider).getBrands();
});
