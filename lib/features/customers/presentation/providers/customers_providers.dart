import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/customers_repository_impl.dart';
import '../../domain/entities/customer.dart';
import '../../domain/repositories/customers_repository.dart';

final customersRepositoryProvider = Provider<CustomersRepository>((ref) {
  return CustomersRepositoryImpl(sl<AppDatabase>());
});

/// فلتر قائمة العملاء.
class CustomersFilter {
  const CustomersFilter({this.search = '', this.status, this.onlyOverdue = false});
  final String search;
  final String? status;
  final bool onlyOverdue;

  CustomersFilter copyWith({String? search, String? status, bool? onlyOverdue, bool clearStatus = false}) {
    return CustomersFilter(
      search: search ?? this.search,
      status: clearStatus ? null : (status ?? this.status),
      onlyOverdue: onlyOverdue ?? this.onlyOverdue,
    );
  }
}

class CustomersFilterNotifier extends Notifier<CustomersFilter> {
  @override
  CustomersFilter build() => const CustomersFilter();

  void setSearch(String v) => state = state.copyWith(search: v);
  void setStatus(String? v) =>
      state = v == null ? state.copyWith(clearStatus: true) : state.copyWith(status: v);
  void toggleOverdue() => state = state.copyWith(onlyOverdue: !state.onlyOverdue);
}

final customersFilterProvider =
    NotifierProvider<CustomersFilterNotifier, CustomersFilter>(
        CustomersFilterNotifier.new);

/// قائمة العملاء (تتفاعل مع الفلتر).
final customersListProvider =
    FutureProvider.autoDispose<List<CustomerListEntry>>((ref) async {
  final repo = ref.watch(customersRepositoryProvider);
  final filter = ref.watch(customersFilterProvider);
  final result = await repo.getCustomers(
    search: filter.search,
    status: filter.status,
    onlyOverdue: filter.onlyOverdue,
  );
  return result.when(
    success: (list) => list,
    failure: (f) => throw Exception(f.message),
  );
});

/// ملف عميل واحد.
final customerProfileProvider =
    FutureProvider.autoDispose.family<CustomerProfile, int>((ref, id) async {
  final repo = ref.watch(customersRepositoryProvider);
  final result = await repo.getProfile(id);
  return result.when(
    success: (p) => p,
    failure: (f) => throw Exception(f.message),
  );
});
