import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/installments_repository_impl.dart';
import '../../domain/entities/installment.dart';
import '../../domain/repositories/installments_repository.dart';

final installmentsRepositoryProvider = Provider<InstallmentsRepository>((ref) {
  return InstallmentsRepositoryImpl(sl<AppDatabase>());
});

class InstallmentsFilter {
  const InstallmentsFilter({this.search = '', this.overdueOnly = false});
  final String search;
  final bool overdueOnly;
  InstallmentsFilter copyWith({String? search, bool? overdueOnly}) =>
      InstallmentsFilter(
          search: search ?? this.search,
          overdueOnly: overdueOnly ?? this.overdueOnly);
}

class InstallmentsFilterNotifier extends Notifier<InstallmentsFilter> {
  @override
  InstallmentsFilter build() => const InstallmentsFilter();
  void setSearch(String v) => state = state.copyWith(search: v);
  void toggleOverdue() =>
      state = state.copyWith(overdueOnly: !state.overdueOnly);
}

final installmentsFilterProvider =
    NotifierProvider<InstallmentsFilterNotifier, InstallmentsFilter>(
        InstallmentsFilterNotifier.new);

final dueInstallmentsProvider =
    FutureProvider.autoDispose<List<DueInstallmentEntry>>((ref) async {
  final repo = ref.watch(installmentsRepositoryProvider);
  final f = ref.watch(installmentsFilterProvider);
  final res = await repo.getDue(search: f.search, overdueOnly: f.overdueOnly);
  return res.when(success: (l) => l, failure: (e) => throw Exception(e.message));
});
