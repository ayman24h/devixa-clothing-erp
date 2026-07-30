import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart';
import '../../domain/entities/dashboard_data.dart';
import '../../domain/repositories/dashboard_repository.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Future<Result<DashboardData>> getDashboardData(int? branchId) async {
    try {
      final dao = _db.dashboardDao;

      final now = DateTime.now();

      final todayStart = DateTime(now.year, now.month, now.day);

      final todayEnd = todayStart.add(const Duration(days: 1));

      final monthStart = DateTime(now.year, now.month, 1);

      final monthEnd = DateTime(now.year, now.month + 1, 1);

      // ==========================
      // Statistics
      // ==========================

      final results = await Future.wait([
        dao.todayNetSales(todayStart, todayEnd, branchId),

        dao.todayCollected(todayStart, todayEnd),

        dao.todayReturns(todayStart, todayEnd, branchId: branchId),

        dao.dueToday(todayStart, todayEnd),

        dao.overdue(todayStart),

        dao.customerCount(branchId),

        dao.productCount(),

        dao.inventoryValue(branchId),

        dao.monthExpenses(monthStart, monthEnd, branchId),

        dao.unreadNotifications(branchId),
      ]);

      final stats = DashboardStats(
        todaySales: results[0] as double,

        todayCollected: results[1] as double,

        todayReturnsCount: (results[2] as (int, double)).$1,

        todayReturnsAmount: (results[2] as (int, double)).$2,

        dueTodayCount: (results[3] as (int, double)).$1,

        dueTodayAmount: (results[3] as (int, double)).$2,

        overdueCount: (results[4] as (int, double)).$1,

        overdueAmount: (results[4] as (int, double)).$2,

        customerCount: results[5] as int,

        productCount: results[6] as int,

        inventoryValue: results[7] as double,

        monthlyExpenses: results[8] as double,

        unreadNotifications: results[9] as int,
      );

      // ==========================
      // Lists & Charts
      // ==========================

      final listResults = await Future.wait([
        dao.dueInstallments(start: todayStart, end: todayEnd),

        dao.dueInstallments(
          start: todayStart,
          end: todayEnd,
          overdueMode: true,
          overdueBefore: todayStart,
        ),

        dao.lowStock(AppConstants.lowStockThreshold, branchId),

        dao.salesLast7Days(branchId),

        dao.collectionBreakdown(todayStart),

        dao.recentSales(branchId),
      ]);

      final todayRows = listResults[0];

      final overdueRows = listResults[1];

      final lowRows = listResults[2];

      final salesPoints = listResults[3];

      final breakdown = listResults[4] as (double, double, double);

      final recent = listResults[5];

      DueInstallment mapDue(dynamic row, {bool overdue = false}) {
        return DueInstallment(
          installmentId: row.installmentId,

          contractId: row.contractId,

          customerId: row.customerId,

          customerName: row.customerName,

          customerCode: row.customerCode,

          phone: row.phone,

          remainingAmount: row.amount - row.paidAmount,

          dueDate: row.dueDate,

          daysLate: overdue ? todayStart.difference(row.dueDate).inDays : 0,
        );
      }

      return Success(
        DashboardData(
          stats: stats,

          todayInstallments: (todayRows as List).map((r) => mapDue(r)).toList(),

          overdueInstallments: (overdueRows as List)
              .map((r) => mapDue(r, overdue: true))
              .toList(),

          lowStock: (lowRows as List)
              .map(
                (r) => LowStockItem(
                  productId: r.productId,

                  name: r.name,

                  code: r.code,

                  available: r.available,

                  minimum: AppConstants.lowStockThreshold,
                ),
              )
              .toList(),

          recentSales: (recent as List)
              .map(
                (r) => RecentSale(
                  invoiceNumber: r.invoiceNumber,

                  customerName: r.customerName,

                  total: r.total,

                  type: r.type,

                  date: r.date,
                ),
              )
              .toList(),

          salesTrend: (salesPoints as List)
              .map((p) => SalesPoint(p.$1, p.$2))
              .toList(),

          collection: CollectionBreakdown(
            collected: breakdown.$1,

            pending: breakdown.$2,

            overdue: breakdown.$3,
          ),
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل لوحة التحكم: $e'));
    }
  }
}
