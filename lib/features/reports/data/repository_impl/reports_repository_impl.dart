import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/report_entities.dart';
import '../../domain/repositories/reports_repository.dart';

class ReportsRepositoryImpl implements ReportsRepository {
  ReportsRepositoryImpl(this._db);
  final db.AppDatabase _db;

  @override
  Future<Result<SalesReportData>> getSalesReport(ReportsFilter filter) async {
    try {
      final r = await _db.reportsDao.salesReport(
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
        branchId: filter.branchId,
        type: filter.type,
      );
      return Success(
        SalesReportData(
          totalSales: r.totalSales,
          salesCount: r.salesCount,
          avgSale: r.avgSale,
          cashSales: r.cashSales,
          installmentSales: r.installmentSales,
          returnAmount: r.returnAmount,
          netSales: r.netSales,
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تقرير المبيعات: $e'));
    }
  }

  @override
  Future<Result<ProfitReportData>> getProfitReport(ReportsFilter filter) async {
    try {
      final r = await _db.reportsDao.profitReport(
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
        branchId: filter.branchId,
      );
      return Success(
        ProfitReportData(
          revenue: r.revenue,
          cogs: r.cogs,
          returnCogs: r.returnCogs,
          grossProfit: r.grossProfit,
          expenses: r.expenses,
          netProfit: r.netProfit,
          returnAmount: r.returnAmount,
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تقرير الأرباح: $e'));
    }
  }

  @override
  Future<Result<ExpensesReportData>> getExpensesReport(
    ReportsFilter filter,
  ) async {
    try {
      final (total, categories) = await _db.reportsDao.expensesReport(
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
        branchId: filter.branchId,
        categoryId: filter.categoryId,
      );
      return Success(
        ExpensesReportData(
          totalExpenses: total,
          byCategory: categories
              .map(
                (c) =>
                    CategoryExpenseData(categoryName: c.name, amount: c.amount),
              )
              .toList(),
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تقرير المصروفات: $e'));
    }
  }

  @override
  Future<Result<InstallmentsReportData>> getInstallmentsReport(
    ReportsFilter filter,
  ) async {
    try {
      final r = await _db.reportsDao.installmentsReport(
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
        branchId: filter.branchId,
      );
      return Success(
        InstallmentsReportData(
          totalCollected: r.totalCollected,
          totalPending: r.totalPending,
          totalOverdue: r.totalOverdue,
          collectedCount: r.collectedCount,
          pendingCount: r.pendingCount,
          overdueCount: r.overdueCount,
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تقرير الأقساط: $e'));
    }
  }

  @override
  Future<Result<CustomersReportData>> getCustomersReport(
    ReportsFilter filter,
  ) async {
    try {
      final r = await _db.reportsDao.customersReport(
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
        branchId: filter.branchId,
      );
      return Success(
        CustomersReportData(
          totalCustomers: r.totalCustomers,
          newThisMonth: r.newThisMonth,
          activeCustomers: r.activeCustomers,
          totalPurchases: r.totalPurchases,
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تقرير العملاء: $e'));
    }
  }

  @override
  Future<Result<InventoryReportData>> getInventoryReport(
    ReportsFilter filter,
  ) async {
    try {
      final r = await _db.reportsDao.inventoryReport(branchId: filter.branchId);
      return Success(
        InventoryReportData(
          totalValue: r.totalValue,
          available: r.available,
          sold: r.sold,
          damaged: r.damaged,
          lowStockCount: r.lowStockCount,
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تقرير المخزون: $e'));
    }
  }

  @override
  Future<Result<List<BestSellingProductData>>> getBestSellingProducts(
    ReportsFilter filter,
  ) async {
    try {
      final rows = await _db.reportsDao.bestSellingProducts(
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
        branchId: filter.branchId,
      );
      return Success(
        rows
            .map(
              (r) => BestSellingProductData(
                productName: r.productName,
                code: r.code,
                quantitySold: r.quantitySold,
                totalRevenue: r.totalRevenue,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تقرير الأكثر مبيعاً: $e'));
    }
  }

  @override
  Future<Result<List<BestEmployeeData>>> getBestEmployees(
    ReportsFilter filter,
  ) async {
    try {
      final rows = await _db.reportsDao.bestEmployees(
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
        branchId: filter.branchId,
      );
      return Success(
        rows
            .map(
              (r) => BestEmployeeData(
                employeeName: r.employeeName,
                salesCount: r.salesCount,
                totalSales: r.totalSales,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تقرير الموظفين: $e'));
    }
  }

  @override
  Future<Result<List<PeriodProfitData>>> getProfitByPeriod(
    ReportsFilter filter,
  ) async {
    try {
      final now = DateTime.now();
      final dateFrom =
          filter.dateFrom ?? DateTime(now.year, now.month, now.day - 7);
      final dateTo = filter.dateTo ?? now;
      final rows = await _db.reportsDao.profitByPeriod(
        dateFrom: dateFrom,
        dateTo: dateTo,
        branchId: filter.branchId,
      );
      return Success(
        rows
            .map(
              (r) => PeriodProfitData(
                label: r.label,
                revenue: r.revenue,
                expenses: r.expenses,
                profit: r.profit,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تقرير الأرباح بالفترة: $e'));
    }
  }
}
