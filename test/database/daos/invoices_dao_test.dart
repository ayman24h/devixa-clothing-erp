import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/invoices_dao.dart';
import 'package:devixa_erp_system/database/daos/sales_dao.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  group('InvoicesDao', () {
    late AppDatabase db;
    late InvoicesDao invoicesDao;
    late SalesDao salesDao;

    setUp(() {
      db = createTestDatabase();
      invoicesDao = db.invoicesDao;
      salesDao = db.salesDao;
    });

    tearDown(() async => await db.close());

    /// Helper: create a cash sale and return the invoice ID.
    Future<int> createCashSale({
      double price = 200,
      String? serialNum,
      String? barcode,
    }) async {
      final productId = await insertTestProduct(
        db,
        purchasePrice: 100,
        cashPrice: price,
      );
      final serialId = await insertTestSerial(
        db,
        productId,
        serialNumber: serialNum,
        barcode: barcode,
      );
      return salesDao.createSale(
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
    }

    group('list', () {
      test('filters by type (cash only)', () async {
        // Create cash sale
        await createCashSale(serialNum: 'SN-L-C1');

        // Create installment sale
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

        final cashInvoices = await invoicesDao.list(type: 'cash');
        expect(cashInvoices.length, 1);
        expect(cashInvoices.first.type, 'cash');

        final installmentInvoices = await invoicesDao.list(type: 'installment');
        expect(installmentInvoices.length, 1);
        expect(installmentInvoices.first.type, 'installment');
      });

      test('filters by status (active only)', () async {
        final inv1 = await createCashSale(price: 200, serialNum: 'SN-L-S1');
        await createCashSale(price: 300, serialNum: 'SN-L-S2');

        // Cancel first invoice
        await invoicesDao.cancelInvoice(inv1);

        final activeInvoices = await invoicesDao.list(status: 'active');
        expect(activeInvoices.length, 1);
        expect(activeInvoices.first.status, 'active');

        // cancelled invoices have deleted_at set, but list() filters by deleted_at IS NULL
        // so cancelled invoices may not appear; verify active count is correct
        expect(activeInvoices.every((i) => i.status == 'active'), isTrue);
      });

      test('filters by search term (invoice number)', () async {
        await createCashSale(serialNum: 'SN-L-SE1');

        // Search by invoice number prefix
        final results = await invoicesDao.list(search: 'INV');
        expect(results.length, 1);
        expect(results.first.number, contains('INV'));

        // Search with non-matching term
        final noResults = await invoicesDao.list(search: 'NONEXISTENT');
        expect(noResults.length, 0);
      });
    });

    group('header and items', () {
      test('returns correct header data for an invoice', () async {
        final customerId = await insertTestCustomer(db, name: 'John Doe');
        final productId = await insertTestProduct(
          db,
          purchasePrice: 100,
          cashPrice: 250,
        );
        final serialId = await insertTestSerial(db, productId);
        final invoiceId = await salesDao.createSale(
          customerId: customerId,
          isInstallment: false,
          discount: 50,
          downPayment: 0,
          installmentCount: 0,
          lines: [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 250,
              warrantyMonths: 12,
            ),
          ],
        );

        final header = await invoicesDao.header(invoiceId);

        expect(header, isNotNull);
        expect(header!.type, 'cash');
        expect(header.customer, 'John Doe');
        expect(header.subtotal, 250);
        expect(header.discount, 50);
        expect(header.total, 200);
        expect(header.paid, 200);
        expect(header.remaining, 0);
        expect(header.status, 'active');
      });

      test('returns correct items for an invoice', () async {
        final productId = await insertTestProduct(db, name: 'Test Phone');
        final serialId = await insertTestSerial(
          db,
          productId,
          serialNumber: 'SN-ITM-01',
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
              price: 200,
              warrantyMonths: 0,
            ),
          ],
        );

        final items = await invoicesDao.items(invoiceId);

        expect(items.length, 1);
        expect(items.first.product, 'Test Phone');
        expect(items.first.serial, 'SN-ITM-01');
        expect(items.first.price, 200);
        expect(items.first.total, 200);
      });
    });

    group('updateHeader', () {
      test('recalculates totals for cash invoice (paid = total)', () async {
        final productId = await insertTestProduct(db, cashPrice: 300);
        final serialId = await insertTestSerial(db, productId);
        final invoiceId = await salesDao.createSale(
          isInstallment: false,
          discount: 0,
          downPayment: 0,
          installmentCount: 0,
          lines: [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 300,
              warrantyMonths: 0,
            ),
          ],
        );

        // Update discount to 50
        await invoicesDao.updateHeader(
          id: invoiceId,
          discount: 50,
          notes: 'Updated notes',
        );

        final updated = await (db.select(
          db.invoices,
        )..where((i) => i.id.equals(invoiceId))).getSingle();
        expect(updated.subtotal, 300);
        expect(updated.discount, 50);
        expect(updated.total, 250);
        expect(updated.paid, 250); // cash: paid = total
        expect(updated.remaining, 0);
        expect(updated.notes, 'Updated notes');
      });

      test('does not change paid amount for installment invoice', () async {
        final productId = await insertTestProduct(
          db,
          cashPrice: 200,
          installmentPrice: 300,
        );
        final serialId = await insertTestSerial(db, productId);
        final customerId = await insertTestCustomer(db);
        final invoiceId = await salesDao.createSale(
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

        // Update discount to 50
        await invoicesDao.updateHeader(id: invoiceId, discount: 50);

        final updated = await (db.select(
          db.invoices,
        )..where((i) => i.id.equals(invoiceId))).getSingle();
        expect(updated.subtotal, 300);
        expect(updated.discount, 50);
        expect(updated.total, 250);
        expect(updated.paid, 100); // installment: paid stays as down payment
        expect(updated.remaining, 150); // 250 - 100
      });

      test('throws exception when invoice is not active', () async {
        final invoiceId = await createCashSale();
        await invoicesDao.cancelInvoice(invoiceId);

        expect(
          () => invoicesDao.updateHeader(id: invoiceId, discount: 10),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('cancelInvoice', () {
      test(
        'sets serials to available, cancels installment contract, records cash refund, and sets status to cancelled',
        () async {
          final productId = await insertTestProduct(
            db,
            purchasePrice: 100,
            cashPrice: 200,
          );
          final serialId = await insertTestSerial(db, productId);
          final invoiceId = await salesDao.createSale(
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

          await invoicesDao.cancelInvoice(invoiceId);

          // Assert: invoice status set to cancelled
          final invoice = await (db.select(
            db.invoices,
          )..where((i) => i.id.equals(invoiceId))).getSingle();
          expect(invoice.status, 'cancelled');
          expect(invoice.deletedAt, isNotNull);

          // Assert: serials returned to available
          final serial = await db.serialsDao.findById(serialId);
          expect(serial!.status, 'available');
          expect(serial.saleDate, isNull);
          expect(serial.invoiceId, isNull);

          // Assert: cash refund recorded
          final transactions = await db.select(db.cashTransactions).get();
          final refunds = transactions
              .where((t) => t.type == 'refund')
              .toList();
          expect(refunds.length, 1);
          expect(refunds.first.amount, 200); // original paid amount
        },
      );

      test('cancels installment contract and installments', () async {
        final productId = await insertTestProduct(
          db,
          cashPrice: 200,
          installmentPrice: 300,
        );
        final serialId = await insertTestSerial(db, productId);
        final customerId = await insertTestCustomer(db);
        final invoiceId = await salesDao.createSale(
          customerId: customerId,
          isInstallment: true,
          discount: 0,
          downPayment: 100,
          installmentCount: 3,
          lines: [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 300,
              warrantyMonths: 0,
            ),
          ],
        );

        await invoicesDao.cancelInvoice(invoiceId);

        // Assert: contract cancelled
        final contract = await (db.select(
          db.installmentContracts,
        )..where((c) => c.invoiceId.equals(invoiceId))).getSingle();
        expect(contract.status, 'cancelled');

        // Assert: all installments cancelled
        final installments = await (db.select(
          db.installments,
        )..where((i) => i.contractId.equals(contract.id))).get();
        expect(installments.every((i) => i.status == 'cancelled'), isTrue);

        // Assert: cash refund for down payment
        final transactions = await db.select(db.cashTransactions).get();
        final refunds = transactions.where((t) => t.type == 'refund').toList();
        expect(refunds.length, 1);
        expect(refunds.first.amount, 100); // down payment
      });

      test('throws exception when invoice is already cancelled', () async {
        final invoiceId = await createCashSale();

        await invoicesDao.cancelInvoice(invoiceId);

        expect(
          () => invoicesDao.cancelInvoice(invoiceId),
          throwsA(isA<Exception>()),
        );
      });
    });
  });
}
