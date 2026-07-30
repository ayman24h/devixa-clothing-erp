import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/sales_dao.dart';
import 'package:devixa_erp_system/features/dashboard/data/repository_impl/dashboard_repository_impl.dart';
import 'package:devixa_erp_system/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_database.dart';

void main() {
  group('DashboardRepositoryImpl', () {
    late AppDatabase db;
    late DashboardRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = DashboardRepositoryImpl(db);
    });

    tearDown(() async => await db.close());

    /// Helper: create a cash sale and return the invoice ID.
    Future<int> createCashSale({double price = 200, int? customerId}) async {
      final productId = await insertTestProduct(
        db,
        name: 'Phone',
        purchasePrice: 100,
        cashPrice: price,
      );
      final serialId = await insertTestSerial(db, productId);
      final invoiceId = await db.salesDao.createSale(
        customerId: customerId,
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

    test(
      'getDashboardData returns Success with complete DashboardData',
      () async {
        final result = await repo.getDashboardData(null);

        expect(result.isSuccess, true);
        final data = (result as Success<DashboardData>).data;
        expect(data.stats, isNotNull);
        expect(data.todayInstallments, isNotNull);
        expect(data.overdueInstallments, isNotNull);
        expect(data.lowStock, isNotNull);
        expect(data.recentSales, isNotNull);
        expect(data.salesTrend, isNotNull);
        expect(data.collection, isNotNull);
      },
    );

    test(
      'getDashboardData returns all stats fields populated correctly',
      () async {
        // Arrange: insert some data
        await insertTestCustomer(db, name: 'Customer A');
        await insertTestCustomer(db, name: 'Customer B');
        await createCashSale(price: 200);
        await insertTestExpense(db, amount: 100);

        // Act
        final result = await repo.getDashboardData(null);

        // Assert
        expect(result.isSuccess, true);
        final stats = (result as Success<DashboardData>).data.stats;
        expect(stats.todaySales, 200);
        expect(stats.customerCount, 2);
        expect(stats.productCount, 1);
        expect(stats.todayReturnsCount, 0);
        expect(stats.todayReturnsAmount, 0);
        expect(stats.unreadNotifications, 0);
      },
    );

    test(
      'getDashboardData todaySales is net of returns (todayNetSales)',
      () async {
        // Arrange: create a sale
        final productId = await insertTestProduct(
          db,
          name: 'Phone',
          purchasePrice: 100,
          cashPrice: 200,
        );
        final serialId = await insertTestSerial(db, productId);
        final invoiceId = await db.salesDao.createSale(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          lines: [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 200,
              warrantyMonths: 12,
            ),
          ],
        );

        // Create and approve a return for this sale
        final items = await (db.select(
          db.invoiceItems,
        )..where((it) => it.invoiceId.equals(invoiceId))).get();
        final returnId = await db.returnsDao.createReturn(
          invoiceId: invoiceId,
          selectedItems: [
            (
              invoiceItemId: items.first.id,
              serialId: serialId,
              productId: productId,
              itemReason: 'Defective',
              condition: 'good',
            ),
          ],
        );
        await db.returnsDao.approveReturn(returnId);

        // Act
        final result = await repo.getDashboardData(null);

        // Assert: todaySales should be 200 - 200 = 0 (net of returns)
        expect(result.isSuccess, true);
        final stats = (result as Success<DashboardData>).data.stats;
        expect(stats.todaySales, 0);
        expect(stats.todayReturnsCount, 1);
        expect(stats.todayReturnsAmount, 200);
      },
    );

    test('getDashboardData salesTrend has 7 data points', () async {
      // Act
      final result = await repo.getDashboardData(null);

      // Assert
      expect(result.isSuccess, true);
      final data = (result as Success<DashboardData>).data;
      expect(data.salesTrend.length, 7);
    });

    test('getDashboardData salesTrend includes today sale value', () async {
      // Arrange
      await createCashSale(price: 300);

      // Act
      final result = await repo.getDashboardData(null);

      // Assert
      expect(result.isSuccess, true);
      final data = (result as Success<DashboardData>).data;
      expect(data.salesTrend.length, 7);
      // The last point is today and should have the sale value
      expect(data.salesTrend.last.value, 300);
    });

    test('getDashboardData collection breakdown sums are correct', () async {
      // Act
      final result = await repo.getDashboardData(null);

      // Assert
      expect(result.isSuccess, true);
      final collection = (result as Success<DashboardData>).data.collection;
      // With no installments, all should be 0
      expect(collection.collected, 0);
      expect(collection.pending, 0);
      expect(collection.overdue, 0);
      expect(collection.total, 0);
    });

    test('getDashboardData lowStock items are returned correctly', () async {
      // Arrange: insert a product with minStock=5 and 2 available serials (below threshold)
      final productId = await insertTestProduct(
        db,
        name: 'Low Stock Product',
        minStock: 5,
      );
      await insertTestSerial(db, productId, status: 'available');
      await insertTestSerial(db, productId, status: 'available');

      // Act
      final result = await repo.getDashboardData(null);

      // Assert
      expect(result.isSuccess, true);
      final lowStock = (result as Success<DashboardData>).data.lowStock;
      // The product has 2 available, which is <= lowStockThreshold (5)
      final matchingItem = lowStock.where(
        (item) => item.productId == productId,
      );
      expect(matchingItem.length, 1);
      expect(matchingItem.first.name, 'Low Stock Product');
      expect(matchingItem.first.available, 2);
    });

    test('getDashboardData recentSales returns recent invoices', () async {
      // Arrange
      final customerId = await insertTestCustomer(db, name: 'Recent Customer');
      await createCashSale(price: 200, customerId: customerId);

      // Act
      final result = await repo.getDashboardData(null);

      // Assert
      expect(result.isSuccess, true);
      final recentSales = (result as Success<DashboardData>).data.recentSales;
      expect(recentSales.length, 1);
      expect(recentSales.first.customerName, 'Recent Customer');
      expect(recentSales.first.total, 200);
      expect(recentSales.first.type, 'cash');
    });

    test('getDashboardData with empty database returns zeros', () async {
      // Act
      final result = await repo.getDashboardData(null);

      // Assert
      expect(result.isSuccess, true);
      final stats = (result as Success<DashboardData>).data.stats;
      expect(stats.todaySales, 0);
      expect(stats.todayCollected, 0);
      expect(stats.customerCount, 0);
      expect(stats.productCount, 0);
      expect(stats.inventoryValue, 0);
      expect(stats.monthlyExpenses, 0);
      expect(stats.unreadNotifications, 0);
    });
  });
}
