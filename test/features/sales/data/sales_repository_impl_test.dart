import 'package:devixa_erp_system/core/errors/failures.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/features/sales/data/repository_impl/sales_repository_impl.dart';
import 'package:devixa_erp_system/features/sales/domain/entities/sale.dart';
import 'package:devixa_erp_system/features/sales/domain/repositories/sales_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_database.dart';

void main() {
  group('SalesRepositoryImpl', () {
    late AppDatabase db;
    late SalesRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = SalesRepositoryImpl(db);
    });

    tearDown(() async => await db.close());

    /// Helper: insert a product + available serial, return both IDs.
    Future<({int productId, int serialId})> createProductAndSerial({
      String name = 'Phone',
      String code = 'PH001',
      double cashPrice = 200,
      double installmentPrice = 250,
      String serialNumber = 'SN-SALES',
      String barcode = 'BC-SALES',
    }) async {
      final productId = await insertTestProduct(
        db,
        name: name,
        code: code,
        purchasePrice: 100,
        cashPrice: cashPrice,
        installmentPrice: installmentPrice,
      );
      final serialId = await insertTestSerial(
        db,
        productId,
        serialNumber: serialNumber,
        barcode: barcode,
      );
      return (productId: productId, serialId: serialId);
    }

    group('createSale', () {
      test('returns Success with invoice ID for cash sale', () async {
        // Arrange
        final product = await createProductAndSerial();
        final input = SaleInput(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          installmentPercentage: 0,
          lines: [
            CartLine(
              serialNumber: 'SN-test',
              serialId: product.serialId,
              productId: product.productId,
              productName: 'Phone',
              cashPrice: 200,
              warrantyMonths: 12,
            ),
          ],
        );

        // Act
        final result = await repo.createSale(input);

        // Assert
        expect(result.isSuccess, true);
        final invoiceId = (result as Success<int>).data;
        expect(invoiceId, greaterThan(0));

        // Verify invoice in DB
        final invoice = await (db.select(
          db.invoices,
        )..where((i) => i.id.equals(invoiceId))).getSingle();
        expect(invoice.type, 'cash');
        expect(invoice.status, 'active');
        expect(invoice.total, 200);
      });

      test('returns Success with invoice ID for installment sale', () async {
        // Arrange
        final product = await createProductAndSerial(installmentPrice: 250);
        final customerId = await insertTestCustomer(
          db,
          name: 'Installment Customer',
        );
        final input = SaleInput(
          customerId: customerId,
          isInstallment: true,
          discount: 0,
          downPayment: 50,
          installmentCount: 4,
          installmentPercentage: 25,
          lines: [
            CartLine(
              serialNumber: 'SN-test',
              serialId: product.serialId,
              productId: product.productId,
              productName: 'Phone',
              cashPrice: 200,
              warrantyMonths: 12,
            ),
          ],
        );

        // Act
        final result = await repo.createSale(input);

        // Assert
        expect(result.isSuccess, true);
        final invoiceId = (result as Success<int>).data;
        expect(invoiceId, greaterThan(0));

        final invoice = await (db.select(
          db.invoices,
        )..where((i) => i.id.equals(invoiceId))).getSingle();
        expect(invoice.type, 'installment');
        expect(invoice.paid, 50);
        expect(invoice.remaining, 200); // 250 - 50
      });

      test('returns Error when lines list is empty', () async {
        // Arrange
        final input = SaleInput(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          installmentPercentage: 0,
          lines: [],
        );

        // Act
        final result = await repo.createSale(input);

        // Assert
        expect(result.isSuccess, false);
        expect((result as Error<int>).failure, isA<BusinessRuleFailure>());
      });

      test(
        'returns Error when serial is not available (already sold)',
        () async {
          // Arrange: insert a serial with status 'sold'
          final productId = await insertTestProduct(db, cashPrice: 200);
          final serialId = await insertTestSerial(
            db,
            productId,
            status: 'sold',
          );
          final input = SaleInput(
            isInstallment: false,
            discount: 0,
            downPayment: 0,
            installmentCount: 0,
            installmentPercentage: 0,
            lines: [
              CartLine(
                serialNumber: 'SN-test',
                serialId: serialId,
                productId: productId,
                productName: 'Phone',
                cashPrice: 200,
                warrantyMonths: 12,
              ),
            ],
          );

          // Act
          final result = await repo.createSale(input);

          // Assert
          expect(result.isSuccess, false);
          expect((result as Error<int>).failure, isA<BusinessRuleFailure>());
        },
      );

      test('returns Error when installment sale has no customer', () async {
        // Arrange
        final product = await createProductAndSerial();
        final input = SaleInput(
          isInstallment: true,
          discount: 0,
          downPayment: 50,
          installmentCount: 3,
          installmentPercentage: 25,
          lines: [
            CartLine(
              serialNumber: 'SN-test',
              serialId: product.serialId,
              productId: product.productId,
              productName: 'Phone',
              cashPrice: 200,
              warrantyMonths: 12,
            ),
          ],
        );

        // Act
        final result = await repo.createSale(input);

        // Assert
        expect(result.isSuccess, false);
        expect((result as Error<int>).failure, isA<BusinessRuleFailure>());
      });
    });

    group('invoiceForPrint', () {
      test('returns Success with print data for an existing invoice', () async {
        // Arrange: create a sale first
        final product = await createProductAndSerial(serialNumber: 'SN-PRINT');
        final customerId = await insertTestCustomer(db, name: 'Print Customer');
        final input = SaleInput(
          customerId: customerId,
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          installmentPercentage: 0,
          lines: [
            CartLine(
              serialNumber: 'SN-test',
              serialId: product.serialId,
              productId: product.productId,
              productName: 'Phone',
              cashPrice: 200,
              warrantyMonths: 12,
            ),
          ],
        );
        final invoiceId = (await repo.createSale(input) as Success<int>).data;

        // Act
        final printData = await repo.invoiceForPrint(invoiceId);

        // Assert
        expect(printData, isNotNull);
        expect(printData['number'], isA<String>());
        expect(printData['date'], isA<DateTime>());
        expect(printData['type'], 'cash');
        expect(printData['customer'], 'Print Customer');
        expect(printData['subtotal'], 200);
        expect(printData['discount'], 0);
        expect(printData['total'], 200);
        expect(printData['paid'], 200);
        expect(printData['remaining'], 0);
        final items = printData['items'] as List;
        expect(items.length, 1);
        expect(items.first['product'], 'Phone');
        expect(items.first['serial'], 'SN-PRINT');
        expect(items.first['price'], 200);
      });

      test('returns data with "عميل نقدي" when no customer assigned', () async {
        // Arrange: create a sale without a customer
        final product = await createProductAndSerial();
        final input = SaleInput(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          installmentPercentage: 0,
          lines: [
            CartLine(
              serialNumber: 'SN-test',
              serialId: product.serialId,
              productId: product.productId,
              productName: 'Phone',
              cashPrice: 200,
              warrantyMonths: 12,
            ),
          ],
        );
        final invoiceId = (await repo.createSale(input) as Success<int>).data;

        // Act
        final printData = await repo.invoiceForPrint(invoiceId);

        // Assert
        expect(printData['customer'], 'Cash Customer');
      });
    });

    group('scan', () {
      test('returns Success with scan result for valid barcode', () async {
        // Arrange
        final product = await createProductAndSerial(barcode: 'BC-SCAN-001');

        // Act
        final result = await repo.scan('BC-SCAN-001');

        // Assert
        expect(result.isSuccess, true);
        final scan = (result as Success).data as SaleScan;
        expect(scan.serialId, product.serialId);
        expect(scan.productId, product.productId);
        expect(scan.productName, 'Phone');
        expect(scan.cashPrice, 200);
        expect(scan.purchasePrice, 100);
        expect(scan.status, 'available');
      });

      test('returns Error(NotFoundFailure) for non-existent barcode', () async {
        // Act
        final result = await repo.scan('NON-EXISTENT');

        // Assert
        expect(result.isSuccess, false);
        expect((result as Error).failure, isA<NotFoundFailure>());
      });
    });
  });
}
