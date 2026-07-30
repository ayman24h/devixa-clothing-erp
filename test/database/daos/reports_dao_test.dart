import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/reports_dao.dart';
import 'package:devixa_erp_system/database/daos/sales_dao.dart';
import 'package:devixa_erp_system/database/daos/returns_dao.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  group('ReportsDao', () {
    late AppDatabase db;
    late ReportsDao reportsDao;
    late SalesDao salesDao;
    late ReturnsDao returnsDao;

    setUp(() {
      db = createTestDatabase();
      reportsDao = db.reportsDao;
      salesDao = db.salesDao;
      returnsDao = db.returnsDao;
    });

    tearDown(() async => await db.close());

    /// Helper: create a cash sale and return invoiceId + serialId + productId.
    Future<({int invoiceId, int serialId, int productId})> createCashSale({
      double price = 200,
      double purchasePrice = 100,
      String? serialNum,
      String? barcode,
    }) async {
      final productId = await insertTestProduct(
        db,
        purchasePrice: purchasePrice,
        cashPrice: price,
      );
      final serialId = await insertTestSerial(
        db,
        productId,
        serialNumber: serialNum,
        barcode: barcode,
      );
      final invoiceId = await salesDao.createSale(
        isInstallment: false,
        discount: 0,
        downPayment: 0,
        installmentCount: 0,
        lines: [
          SaleLine(
            serialId: serialId,
            productId: productId,
            price: price,
            warrantyMonths: 0,
          ),
        ],
      );
      return (invoiceId: invoiceId, serialId: serialId, productId: productId);
    }

    group('salesReport', () {
      test('returns correct totals for cash and installment sales', () async {
        // Cash sale
        await createCashSale(serialNum: 'SN-SR-01');

        // Installment sale
        final productId = await insertTestProduct(
          db,
          purchasePrice: 100,
          cashPrice: 200,
          installmentPrice: 300,
        );
        final serialId = await insertTestSerial(db, productId);
        final customerId = await insertTestCustomer(db);
        await salesDao.createSale(
          customerId: customerId,
          isInstallment: true,
          discount: 0,
          downPayment: 100,
          installmentCount: 2,
          lines: [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 300,
              warrantyMonths: 0,
            ),
          ],
        );

        final report = await reportsDao.salesReport();

        expect(report.totalSales, 500); // 200 + 300
        expect(report.salesCount, 2);
        expect(report.cashSales, 200);
        expect(report.installmentSales, 300);
        expect(report.returnAmount, 0);
        expect(report.netSales, 500);
        expect(report.avgSale, 250); // 500 / 2
      });

      test('excludes cancelled invoices from totals', () async {
        await createCashSale(price: 200, serialNum: 'SN-C1');
        final sale2 = await createCashSale(price: 300, serialNum: 'SN-C2');

        // Cancel the second invoice
        await db.invoicesDao.cancelInvoice(sale2.invoiceId);

        final report = await reportsDao.salesReport();

        expect(report.salesCount, 1);
        expect(report.totalSales, 200);
        expect(report.netSales, 200);
      });

      test('subtracts approved return amount from netSales', () async {
        final sale = await createCashSale(price: 200, serialNum: 'SN-SR-03');

        // Create and approve a return
        final items = await (db.select(
          db.invoiceItems,
        )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
        final returnId = await returnsDao.createReturn(
          invoiceId: sale.invoiceId,
          selectedItems: [
            (
              invoiceItemId: items.first.id,
              serialId: sale.serialId,
              productId: sale.productId,
              itemReason: null,
              condition: 'good',
            ),
          ],
        );
        await returnsDao.approveReturn(returnId);

        final report = await reportsDao.salesReport();

        expect(report.totalSales, 200);
        expect(report.returnAmount, 200);
        expect(report.netSales, 0); // 200 - 200
      });
    });

    group('profitReport', () {
      test(
        'calculates revenue, cogs, grossProfit, expenses, and netProfit correctly',
        () async {
          await createCashSale(
            price: 200,
            purchasePrice: 100,
            serialNum: 'SN-PR-01',
          );

          // Add an expense
          await insertTestExpense(db, amount: 30);

          final report = await reportsDao.profitReport();

          expect(report.revenue, 200);
          expect(report.cogs, 100);
          expect(report.returnCogs, 0);
          expect(report.grossProfit, 100); // 200 - 100
          expect(report.expenses, 30);
          expect(report.netProfit, 70); // 100 - 30
          expect(report.returnAmount, 0);
        },
      );

      test(
        'subtracts approved return from revenue and return cogs from cogs',
        () async {
          final sale = await createCashSale(
            price: 200,
            purchasePrice: 100,
            serialNum: 'SN-PR-02',
          );

          // Create and approve a return
          final items = await (db.select(
            db.invoiceItems,
          )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
          final returnId = await returnsDao.createReturn(
            invoiceId: sale.invoiceId,
            selectedItems: [
              (
                invoiceItemId: items.first.id,
                serialId: sale.serialId,
                productId: sale.productId,
                itemReason: null,
                condition: 'good',
              ),
            ],
          );
          await returnsDao.approveReturn(returnId);

          final report = await reportsDao.profitReport();

          expect(report.returnAmount, 200);
          expect(report.revenue, 0); // 200 - 200 (net of returns)
          expect(report.returnCogs, 100);
          expect(report.cogs, 0); // 100 - 100 (net of return cogs)
          expect(report.grossProfit, 0);
        },
      );

      test('does NOT subtract pending return from revenue or cogs', () async {
        final sale = await createCashSale(
          price: 200,
          purchasePrice: 100,
          serialNum: 'SN-PR-03',
        );

        // Create a return but do NOT approve it (stays pending)
        final items = await (db.select(
          db.invoiceItems,
        )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
        await returnsDao.createReturn(
          invoiceId: sale.invoiceId,
          selectedItems: [
            (
              invoiceItemId: items.first.id,
              serialId: sale.serialId,
              productId: sale.productId,
              itemReason: null,
              condition: 'good',
            ),
          ],
        );

        final report = await reportsDao.profitReport();

        // Pending return should NOT affect the report
        expect(report.returnAmount, 0);
        expect(report.revenue, 200);
        expect(report.cogs, 100);
        expect(report.grossProfit, 100);
      });
    });

    group('bestSellingProducts', () {
      test('returns quantity and revenue subtracting returned items', () async {
        // Product 1: 2 sales, 1 returned
        final productId1 = await insertTestProduct(
          db,
          purchasePrice: 100,
          cashPrice: 200,
        );
        final serialId1a = await insertTestSerial(db, productId1);
        final serialId1b = await insertTestSerial(db, productId1);

        final inv1 = await salesDao.createSale(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          lines: [
            SaleLine(
              serialId: serialId1a,
              productId: productId1,
              price: 200,
              warrantyMonths: 0,
            ),
          ],
        );
        await salesDao.createSale(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          lines: [
            SaleLine(
              serialId: serialId1b,
              productId: productId1,
              price: 200,
              warrantyMonths: 0,
            ),
          ],
        );

        // Return one of the two items
        final items = await (db.select(
          db.invoiceItems,
        )..where((it) => it.invoiceId.equals(inv1))).get();
        final returnId = await returnsDao.createReturn(
          invoiceId: inv1,
          selectedItems: [
            (
              invoiceItemId: items.first.id,
              serialId: serialId1a,
              productId: productId1,
              itemReason: null,
              condition: 'good',
            ),
          ],
        );
        await returnsDao.approveReturn(returnId);

        final result = await reportsDao.bestSellingProducts();

        expect(result.length, 1);
        expect(result.first.productName, 'Test Product');
        expect(result.first.quantitySold, 1); // 2 sold - 1 returned
        expect(result.first.totalRevenue, 200); // 400 - 200 returned
      });
    });

    group('installmentsReport', () {
      test('filters collected installments by payment_date', () async {
        // Create an installment sale
        final productId = await insertTestProduct(
          db,
          purchasePrice: 100,
          cashPrice: 200,
          installmentPrice: 300,
        );
        final serialId = await insertTestSerial(db, productId);
        final customerId = await insertTestCustomer(db);
        await salesDao.createSale(
          customerId: customerId,
          isInstallment: true,
          discount: 0,
          downPayment: 100,
          installmentCount: 2,
          lines: [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 300,
              warrantyMonths: 0,
            ),
          ],
        );

        // Pay one installment
        final installments = await db.select(db.installments).get();
        final firstInstallment = installments.firstWhere(
          (i) => i.installmentNumber == 1,
        );
        await db.installmentsDao.receivePayment(
          installmentId: firstInstallment.id,
          amount: 100,
        );

        // Report with wide date range
        final report = await reportsDao.installmentsReport(
          dateFrom: DateTime(2020, 1, 1),
          dateTo: DateTime(2030, 12, 31),
        );

        expect(report.collectedCount, 1);
        expect(report.totalCollected, 100);
      });
    });

    group('customersReport', () {
      test('applies date filter to totalPurchases', () async {
        // Insert a customer
        final customerId = await insertTestCustomer(db);

        // Create a sale with today's date
        await db
            .into(db.invoices)
            .insert(
              InvoicesCompanion.insert(
                invoiceNumber: 'INV-CR-01',
                customerId: Value(customerId),
                type: 'cash',
                subtotal: const Value(500),
                total: const Value(500),
                paid: const Value(500),
                status: const Value('active'),
                invoiceDate: Value(DateTime(2025, 6, 15)),
              ),
            );

        // Date range that includes the sale
        final reportInRange = await reportsDao.customersReport(
          dateFrom: DateTime(2025, 1, 1),
          dateTo: DateTime(2025, 12, 31),
        );
        expect(reportInRange.totalPurchases, 500);

        // Date range that excludes the sale
        final reportOutOfRange = await reportsDao.customersReport(
          dateFrom: DateTime(2026, 1, 1),
          dateTo: DateTime(2026, 12, 31),
        );
        expect(reportOutOfRange.totalPurchases, 0);
      });
    });

    group('inventoryReport', () {
      test(
        'returns correct counts of available, sold, damaged, and lowStock',
        () async {
          final productId = await insertTestProduct(
            db,
            purchasePrice: 100,
            cashPrice: 200,
            minStock: 3,
          );

          // 5 available serials
          for (var i = 1; i <= 5; i++) {
            await insertTestSerial(db, productId, status: 'available');
          }

          // 2 sold serials
          for (var i = 1; i <= 2; i++) {
            await insertTestSerial(db, productId, status: 'sold');
          }

          // 1 damaged serial
          await insertTestSerial(db, productId, status: 'damaged');

          // 1 lost serial
          await insertTestSerial(db, productId, status: 'lost');

          final report = await reportsDao.inventoryReport();

          expect(report.available, 5);
          expect(report.sold, 2);
          expect(report.damaged, 2); // damaged + lost
          expect(report.totalValue, 500); // 5 available * 100 purchase price
          // minStock is 3, available is 5 → not low stock
          expect(report.lowStockCount, 0);
        },
      );

      test('counts low stock when available serials <= minStock', () async {
        final productId = await insertTestProduct(
          db,
          purchasePrice: 100,
          cashPrice: 200,
          minStock: 5,
        );

        // Only 2 available (below minStock of 5)
        await insertTestSerial(db, productId, status: 'available');
        await insertTestSerial(db, productId, status: 'available');

        final report = await reportsDao.inventoryReport();

        expect(report.lowStockCount, 1);
      });
    });
  });
}
