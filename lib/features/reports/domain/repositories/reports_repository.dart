import '../../../../core/utils/result.dart';
import '../entities/report_entities.dart';

abstract class ReportsRepository {
  Future<Result<SalesReportData>> getSalesReport(ReportsFilter filter);
  Future<Result<ProfitReportData>> getProfitReport(ReportsFilter filter);
  Future<Result<ExpensesReportData>> getExpensesReport(ReportsFilter filter);
  Future<Result<InstallmentsReportData>> getInstallmentsReport(ReportsFilter filter);
  Future<Result<CustomersReportData>> getCustomersReport(ReportsFilter filter);
  Future<Result<InventoryReportData>> getInventoryReport(ReportsFilter filter);
  Future<Result<List<BestSellingProductData>>> getBestSellingProducts(ReportsFilter filter);
  Future<Result<List<BestEmployeeData>>> getBestEmployees(ReportsFilter filter);
  Future<Result<List<PeriodProfitData>>> getProfitByPeriod(ReportsFilter filter);
}
