import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/suppliers_repository_impl.dart';
import '../../domain/entities/supplier.dart';
import '../../domain/repositories/suppliers_repository.dart';

final suppliersRepositoryProvider = Provider<SuppliersRepository>((ref) {
  return SuppliersRepositoryImpl(sl<AppDatabase>());
});

// ---- Filter ----

class SuppliersFilter {
  const SuppliersFilter({this.search = '', this.status});
  final String search;
  final String? status;

  SuppliersFilter copyWith({
    String? search,
    String? status,
    bool clearStatus = false,
  }) {
    return SuppliersFilter(
      search: search ?? this.search,
      status: clearStatus ? null : (status ?? this.status),
    );
  }
}

class SuppliersFilterNotifier extends Notifier<SuppliersFilter> {
  @override
  SuppliersFilter build() => const SuppliersFilter();

  void setSearch(String v) => state = state.copyWith(search: v);
  void setStatus(String? v) => state =
      v == null ? state.copyWith(clearStatus: true) : state.copyWith(status: v);
}

final suppliersFilterProvider =
    NotifierProvider<SuppliersFilterNotifier, SuppliersFilter>(
        SuppliersFilterNotifier.new);

// ---- List ----

final suppliersListProvider =
    FutureProvider.autoDispose<List<SupplierListEntry>>((ref) async {
  final repo = ref.watch(suppliersRepositoryProvider);
  final filter = ref.watch(suppliersFilterProvider);
  final result =
      await repo.getSuppliers(search: filter.search, status: filter.status);
  return result.when(
    success: (list) => list,
    failure: (f) => throw Exception(f.message),
  );
});

// ---- Profile ----

final supplierProfileProvider =
    FutureProvider.autoDispose.family<SupplierProfile, int>((ref, id) async {
  final repo = ref.watch(suppliersRepositoryProvider);
  final result = await repo.getProfile(id);
  return result.when(
    success: (p) => p,
    failure: (f) => throw Exception(f.message),
  );
});
