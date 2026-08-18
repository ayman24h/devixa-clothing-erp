import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../../../database/daos/reports_dao.dart';
export '../../../../database/daos/reports_dao.dart';
import '../../data/repository_impl/reports_repository_impl.dart';
import '../../domain/entities/report_entities.dart';
import '../../domain/repositories/reports_repository.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepositoryImpl(sl<AppDatabase>());
});

// ---- Filter controller ----

class ReportsFilterNotifier extends Notifier<ReportsFilter> {
  @override
  ReportsFilter build() {
    final now = DateTime.now();
    return ReportsFilter(
      dateFrom: DateTime(now.year, now.month, 1),
      dateTo: now,
    );
  }

  void setDateFrom(DateTime? d) => state = state.copyWith(
      dateFrom: d, clearDateFrom: d == null);
  void setDateTo(DateTime? d) => state = state.copyWith(
      dateTo: d, clearDateTo: d == null);
  void setType(String? t) => state = state.copyWith(
      type: t, clearType: t == null);
  void setCategory(int? c) => state = state.copyWith(
      categoryId: c, clearCategory: c == null);
  void reset() {
    final now = DateTime.now();
    state = ReportsFilter(
      dateFrom: DateTime(now.year, now.month, 1),
      dateTo: now,
    );
  }
}

final reportsFilterProvider =
    NotifierProvider<ReportsFilterNotifier, ReportsFilter>(
        ReportsFilterNotifier.new);

// ---- Report data providers ----

final salesReportProvider =
    FutureProvider.autoDispose<SalesReportData>((ref) async {
  final repo = ref.watch(reportsRepositoryProvider);
  final filter = ref.watch(reportsFilterProvider);
  final result = await repo.getSalesReport(filter);
  return result.when(
    success: (d) => d,
    failure: (f) => throw Exception(f.message),
  );
});

final profitReportProvider =
    FutureProvider.autoDispose<ProfitReportData>((ref) async {
  final repo = ref.watch(reportsRepositoryProvider);
  final filter = ref.watch(reportsFilterProvider);
  final result = await repo.getProfitReport(filter);
  return result.when(
    success: (d) => d,
    failure: (f) => throw Exception(f.message),
  );
});

final expensesReportProvider =
    FutureProvider.autoDispose<ExpensesReportData>((ref) async {
  final repo = ref.watch(reportsRepositoryProvider);
  final filter = ref.watch(reportsFilterProvider);
  final result = await repo.getExpensesReport(filter);
  return result.when(
    success: (d) => d,
    failure: (f) => throw Exception(f.message),
  );
});

final installmentsReportProvider =
    FutureProvider.autoDispose<InstallmentsReportData>((ref) async {
  final repo = ref.watch(reportsRepositoryProvider);
  final filter = ref.watch(reportsFilterProvider);
  final result = await repo.getInstallmentsReport(filter);
  return result.when(
    success: (d) => d,
    failure: (f) => throw Exception(f.message),
  );
});

final customersReportProvider =
    FutureProvider.autoDispose<CustomersReportData>((ref) async {
  final repo = ref.watch(reportsRepositoryProvider);
  final filter = ref.watch(reportsFilterProvider);
  final result = await repo.getCustomersReport(filter);
  return result.when(
    success: (d) => d,
    failure: (f) => throw Exception(f.message),
  );
});

final inventoryReportProvider =
    FutureProvider.autoDispose<InventoryReportData>((ref) async {
  final repo = ref.watch(reportsRepositoryProvider);
  final filter = ref.watch(reportsFilterProvider);
  final result = await repo.getInventoryReport(filter);
  return result.when(
    success: (d) => d,
    failure: (f) => throw Exception(f.message),
  );
});

final bestSellingProductsProvider =
    FutureProvider.autoDispose<List<BestSellingProductData>>((ref) async {
  final repo = ref.watch(reportsRepositoryProvider);
  final filter = ref.watch(reportsFilterProvider);
  final result = await repo.getBestSellingProducts(filter);
  return result.when(
    success: (d) => d,
    failure: (f) => throw Exception(f.message),
  );
});

final bestEmployeesProvider =
    FutureProvider.autoDispose<List<BestEmployeeData>>((ref) async {
  final repo = ref.watch(reportsRepositoryProvider);
  final filter = ref.watch(reportsFilterProvider);
  final result = await repo.getBestEmployees(filter);
  return result.when(
    success: (d) => d,
    failure: (f) => throw Exception(f.message),
  );
});

final topProfitableProductsProvider =
    FutureProvider.autoDispose<List<TopProfitableProductRow>>((ref) async {
  final db = sl<AppDatabase>();
  final filter = ref.watch(reportsFilterProvider);
  return db.reportsDao.topProfitableProducts(
    dateFrom: filter.dateFrom,
    dateTo: filter.dateTo,
    limit: 15,
  );
});

final deadStockProductsProvider =
    FutureProvider.autoDispose<List<DeadStockProductRow>>((ref) async {
  final db = sl<AppDatabase>();
  return db.reportsDao.deadStockProducts(daysThreshold: 60);
});

final lowStockProductsProvider =
    FutureProvider.autoDispose<List<LowStockProductRow>>((ref) async {
  final db = sl<AppDatabase>();
  return db.reportsDao.lowStockProducts();
});
