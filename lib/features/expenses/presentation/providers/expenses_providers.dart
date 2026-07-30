import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/expenses_repository_impl.dart';
import '../../domain/entities/expense.dart';
import '../../domain/repositories/expenses_repository.dart';

final expensesRepositoryProvider = Provider<ExpensesRepository>((ref) {
  return ExpensesRepositoryImpl(sl<AppDatabase>());
});

// ---- Filter ----

class ExpensesFilter {
  const ExpensesFilter({
    this.search = '',
    this.categoryId,
  });
  final String search;
  final int? categoryId;

  ExpensesFilter copyWith({
    String? search,
    int? categoryId,
    bool clearCategory = false,
  }) {
    return ExpensesFilter(
      search: search ?? this.search,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    );
  }
}

class ExpensesFilterNotifier extends Notifier<ExpensesFilter> {
  @override
  ExpensesFilter build() => const ExpensesFilter();

  void setSearch(String v) => state = state.copyWith(search: v);
  void setCategory(int? id) => state = id == null
      ? state.copyWith(clearCategory: true)
      : state.copyWith(categoryId: id);
}

final expensesFilterProvider =
    NotifierProvider<ExpensesFilterNotifier, ExpensesFilter>(
        ExpensesFilterNotifier.new);

// ---- List ----

final expensesListProvider =
    FutureProvider.autoDispose<List<ExpenseListEntry>>((ref) async {
  final repo = ref.watch(expensesRepositoryProvider);
  final filter = ref.watch(expensesFilterProvider);
  final result = await repo.getExpenses(
    search: filter.search,
    categoryId: filter.categoryId,
  );
  return result.when(
    success: (list) => list,
    failure: (f) => throw Exception(f.message),
  );
});

// ---- Categories ----

final expenseCategoriesProvider =
    FutureProvider.autoDispose<List<ExpenseCategoryEntry>>((ref) async {
  return ref.watch(expensesRepositoryProvider).getCategories();
});

// ---- Monthly summary ----

final expenseMonthlySummaryProvider =
    FutureProvider.autoDispose<MonthlyExpenseSummary>((ref) async {
  final now = DateTime.now();
  final monthStart = DateTime(now.year, now.month, 1);
  final repo = ref.watch(expensesRepositoryProvider);
  final result = await repo.getMonthlySummary(monthStart, null);
  return result.when(
    success: (s) => s,
    failure: (f) => throw Exception(f.message),
  );
});
