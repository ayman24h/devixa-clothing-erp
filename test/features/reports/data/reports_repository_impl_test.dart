import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/sales_dao.dart';
import 'package:devixa_erp_system/features/reports/data/repository_impl/reports_repository_impl.dart';
import 'package:devixa_erp_system/features/reports/domain/entities/report_entities.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_database.dart';

void main() {
  group('ReportsRepositoryImpl', () {
    late AppDatabase db;
    late ReportsRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = ReportsRepositoryImpl(db);
    });

    tearDown(() async => await db.close());

    /// Helper: create a cash sale and return the invoice ID.
    Future<int> createCashSale({
      double price = 200,
      double purchasePrice = 100,
      int? employeeId,
      int? customerId,
    }) async {
      final productId = await insertTestProduct(
        db,
        name: 'Phone',
        purchasePrice: purchasePrice,
        cashPrice: price,
      );
      final serialId = await insertTestSerial(db, productId);
      final invoiceId = await db.salesDao.createSale(
        customerId: customerId,
        employeeId: employeeId,
        isInstallment: false,
        discount: 0,
        downPayment: 0,
        installmentCount: 0,
        lines: [
          SaleLine(
            serialId: serialId,
            productId: productId,
            price: price,
            warrantyMonths: 12,
          ),
        ],
      );
      return invoiceId;
    }

    group('getSalesReport', () {
      test(
        'returns Success with correct sales data when invoices exist',
        () async {
          // Arrange: create two cash sales
          await createCashSale(price: 200);
          await createCashSale(price: 300);

          // Act
          final result = await repo.getSalesReport(const ReportsFilter());

          // Assert
          expect(result.isSuccess, true);
          final data = (result as Success<SalesReportData>).data;
          expect(data.salesCount, 2);
          expect(data.totalSales, 500);
          expect(data.cashSales, 500);
          expect(data.installmentSales, 0);
          expect(data.avgSale, 250);
          expect(data.returnAmount, 0);
          expect(data.netSales, 500);
        },
      );

      test('returns Success with zeros when no invoices exist', () async {
        final result = await repo.getSalesReport(const ReportsFilter());

        expect(result.isSuccess, true);
        final data = (result as Success<SalesReportData>).data;
        expect(data.salesCount, 0);
        expect(data.totalSales, 0);
        expect(data.avgSale, 0);
        expect(data.netSales, 0);
      });

      test('returns Success filtering by type cash only', () async {
        await createCashSale(price: 200);

        // Create an installment sale
        final productId = await insertTestProduct(
          db,
          cashPrice: 200,
          installmentPrice: 250,
        );
        final serialId = await insertTestSerial(db, productId);
        final customerId = await insertTestCustomer(db);
        await db.salesDao.createSale(
          customerId: customerId,
          isInstallment: true,
          discount: 0,
          downPayment: 50,
          installmentCount: 4,
          lines: [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 250,
              warrantyMonths: 12,
            ),
          ],
        );

        final result = await repo.getSalesReport(
          const ReportsFilter(type: 'cash'),
        );

        expect(result.isSuccess, true);
        final data = (result as Success<SalesReportData>).data;
        expect(data.salesCount, 1);
        expect(data.cashSales, 200);
        expect(data.installmentSales, 0);
      });
    });

    group('getProfitReport', () {
      test(
        'returns Success with correct profit data including returnCogs',
        () async {
          // Arrange: create a sale with known purchase price
          await createCashSale(price: 200, purchasePrice: 100);

          // Act
          final result = await repo.getProfitReport(const ReportsFilter());

          // Assert
          expect(result.isSuccess, true);
          final data = (result as Success<ProfitReportData>).data;
          expect(data.revenue, 200);
          expect(data.cogs, 100);
          expect(data.returnCogs, 0);
          expect(data.grossProfit, 100); // revenue - cogs + returnCogs
          expect(data.returnAmount, 0);
        },
      );

      test('returns Success with zeros when no data', () async {
        final result = await repo.getProfitReport(const ReportsFilter());

        expect(result.isSuccess, true);
        final data = (result as Success<ProfitReportData>).data;
        expect(data.revenue, 0);
        expect(data.cogs, 0);
        expect(data.netProfit, 0);
      });
    });

    group('getExpensesReport', () {
      test('returns Success with total and categories', () async {
        // Arrange
        final categoryId = await insertTestExpenseCategory(db, name: 'Rent');
        await insertTestExpense(db, amount: 500, categoryId: categoryId);
        await insertTestExpense(db, amount: 300, categoryId: categoryId);

        // Act
        final result = await repo.getExpensesReport(const ReportsFilter());

        // Assert
        expect(result.isSuccess, true);
        final data = (result as Success<ExpensesReportData>).data;
        expect(data.totalExpenses, 800);
        expect(data.byCategory.length, 1);
        expect(data.byCategory.first.categoryName, 'Rent');
        expect(data.byCategory.first.amount, 800);
      });

      test('returns Success with zero total when no expenses', () async {
        final result = await repo.getExpensesReport(const ReportsFilter());

        expect(result.isSuccess, true);
        final data = (result as Success<ExpensesReportData>).data;
        expect(data.totalExpenses, 0);
        expect(data.byCategory, isEmpty);
      });
    });

    group('getInstallmentsReport', () {
      test('returns Success with collected/pending/overdue values', () async {
        // Arrange: create an installment sale
        final productId = await insertTestProduct(
          db,
          cashPrice: 200,
          installmentPrice: 250,
        );
        final serialId = await insertTestSerial(db, productId);
        final customerId = await insertTestCustomer(db);
        await db.salesDao.createSale(
          customerId: customerId,
          isInstallment: true,
          discount: 0,
          downPayment: 50,
          installmentCount: 4,
          lines: [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 250,
              warrantyMonths: 12,
            ),
          ],
        );

        // Act
        final result = await repo.getInstallmentsReport(const ReportsFilter());

        // Assert
        expect(result.isSuccess, true);
        final data = (result as Success<InstallmentsReportData>).data;
        expect(data.pendingCount, 4);
        expect(
          data.totalPending,
          200,
        ); // 250 - 50 = 200 remaining, 4 installments of 50
        expect(data.collectedCount, 0);
        expect(data.totalCollected, 0);
      });

      test('returns Success with zeros when no installments', () async {
        final result = await repo.getInstallmentsReport(const ReportsFilter());

        expect(result.isSuccess, true);
        final data = (result as Success<InstallmentsReportData>).data;
        expect(data.totalCollected, 0);
        expect(data.totalPending, 0);
        expect(data.totalOverdue, 0);
      });
    });

    group('getCustomersReport', () {
      test('returns Success with customer counts and purchases', () async {
        // Arrange
        await insertTestCustomer(db, name: 'Customer A');
        await insertTestCustomer(db, name: 'Customer B');
        await createCashSale(price: 200);

        // Act
        final result = await repo.getCustomersReport(const ReportsFilter());

        // Assert
        expect(result.isSuccess, true);
        final data = (result as Success<CustomersReportData>).data;
        expect(data.totalCustomers, 2);
        expect(data.totalPurchases, 200);
      });

      test('returns Success with zeros when no customers', () async {
        final result = await repo.getCustomersReport(const ReportsFilter());

        expect(result.isSuccess, true);
        final data = (result as Success<CustomersReportData>).data;
        expect(data.totalCustomers, 0);
        expect(data.totalPurchases, 0);
      });
    });

    group('getInventoryReport', () {
      test('returns Success with inventory counts', () async {
        // Arrange: insert products with serials in various states
        final productId1 = await insertTestProduct(
          db,
          name: 'Product A',
          purchasePrice: 100,
        );
        await insertTestSerial(db, productId1, status: 'available');
        await insertTestSerial(db, productId1, status: 'available');
        await insertTestSerial(db, productId1, status: 'sold');

        final productId2 = await insertTestProduct(
          db,
          name: 'Product B',
          purchasePrice: 50,
          minStock: 5,
        );
        await insertTestSerial(db, productId2, status: 'damaged');

        // Act
        final result = await repo.getInventoryReport(const ReportsFilter());

        // Assert
        expect(result.isSuccess, true);
        final data = (result as Success<InventoryReportData>).data;
        expect(data.available, 2); // S1, S2
        expect(data.sold, 1); // S3
        expect(data.damaged, 1); // S4
        expect(data.totalValue, 200); // 2 available * 100 purchase price
      });

      test('returns Success with zeros when no inventory', () async {
        final result = await repo.getInventoryReport(const ReportsFilter());

        expect(result.isSuccess, true);
        final data = (result as Success<InventoryReportData>).data;
        expect(data.available, 0);
        expect(data.sold, 0);
        expect(data.damaged, 0);
        expect(data.totalValue, 0);
      });
    });

    group('getBestSellingProducts', () {
      test('returns Success with list of best selling products', () async {
        // Arrange: create sales for two products
        final productId1 = await insertTestProduct(
          db,
          name: 'Phone',
          cashPrice: 200,
        );
        final serialId1 = await insertTestSerial(db, productId1);
        await db.salesDao.createSale(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          lines: [
            SaleLine(
              serialId: serialId1,
              productId: productId1,
              price: 200,
              warrantyMonths: 12,
            ),
          ],
        );

        final productId2 = await insertTestProduct(
          db,
          name: 'Laptop',
          cashPrice: 500,
        );
        final serialId2 = await insertTestSerial(db, productId2);
        final serialId3 = await insertTestSerial(db, productId2);
        await db.salesDao.createSale(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          lines: [
            SaleLine(
              serialId: serialId2,
              productId: productId2,
              price: 500,
              warrantyMonths: 12,
            ),
          ],
        );
        await db.salesDao.createSale(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          lines: [
            SaleLine(
              serialId: serialId3,
              productId: productId2,
              price: 500,
              warrantyMonths: 12,
            ),
          ],
        );

        // Act
        final result = await repo.getBestSellingProducts(const ReportsFilter());

        // Assert
        expect(result.isSuccess, true);
        final list = (result as Success<List<BestSellingProductData>>).data;
        expect(list.length, 2);
        // Laptop should be first (2 sold vs 1)
        expect(list.first.productName, 'Laptop');
        expect(list.first.quantitySold, 2);
        expect(list.first.totalRevenue, 1000);
      });

      test('returns Success with empty list when no sales', () async {
        final result = await repo.getBestSellingProducts(const ReportsFilter());

        expect(result.isSuccess, true);
        final list = (result as Success<List<BestSellingProductData>>).data;
        expect(list, isEmpty);
      });
    });

    group('getBestEmployees', () {
      test('returns Success with list of best employees', () async {
        // Arrange: create a user and sales associated with them
        final employeeId = await insertTestUser(
          db,
          username: 'emp1',
          fullName: 'Employee One',
        );
        await createCashSale(price: 200, employeeId: employeeId);
        await createCashSale(price: 300, employeeId: employeeId);

        // Act
        final result = await repo.getBestEmployees(const ReportsFilter());

        // Assert
        expect(result.isSuccess, true);
        final list = (result as Success<List<BestEmployeeData>>).data;
        expect(list.length, 1);
        expect(list.first.employeeName, 'Employee One');
        expect(list.first.salesCount, 2);
        expect(list.first.totalSales, 500);
      });

      test('returns Success with empty list when no sales', () async {
        final result = await repo.getBestEmployees(const ReportsFilter());

        expect(result.isSuccess, true);
        final list = (result as Success<List<BestEmployeeData>>).data;
        expect(list, isEmpty);
      });
    });

    group('getProfitByPeriod', () {
      test('returns Success with period data for last 7 days', () async {
        // Arrange: create a sale today
        await createCashSale(price: 200, purchasePrice: 100);

        // Act
        final result = await repo.getProfitByPeriod(const ReportsFilter());

        // Assert
        expect(result.isSuccess, true);
        final list = (result as Success<List<PeriodProfitData>>).data;
        // Should have 8 data points (0..7 days inclusive)
        expect(list.length, 8);
        // The last entry should be today and have revenue
        final todayEntry = list.last;
        expect(todayEntry.revenue, 200);
        expect(todayEntry.profit, 100); // 200 revenue - 100 cogs
      });

      test('returns Success with period data when no sales', () async {
        final result = await repo.getProfitByPeriod(const ReportsFilter());

        expect(result.isSuccess, true);
        final list = (result as Success<List<PeriodProfitData>>).data;
        expect(list.length, 8);
        for (final entry in list) {
          expect(entry.revenue, 0);
          expect(entry.expenses, 0);
          expect(entry.profit, 0);
        }
      });
    });
  });
}
