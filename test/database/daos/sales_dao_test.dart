import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/sales_dao.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  group('SalesDao', () {
    late AppDatabase db;
    late SalesDao salesDao;

    setUp(() {
      db = createTestDatabase();
      salesDao = db.salesDao;
    });

    tearDown(() async => await db.close());

    group('createSale - cash invoice', () {
      test(
        'creates invoice with correct totals, items, serials, stock movement, and cash transaction',
        () async {
          // Arrange
          final productId = await insertTestProduct(
            db,
            name: 'Phone',
            purchasePrice: 100,
            cashPrice: 200,
          );
          final serialId = await insertTestSerial(db, productId);

          final lines = [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 200,
              warrantyMonths: 12,
            ),
          ];

          // Act
          final invoiceId = await salesDao.createSale(
            isInstallment: false,
            discount: 0,
            downPayment: 0,
            installmentCount: 0,
            lines: lines,
          );

          // Assert: invoice created with correct totals
          final invoice = await (db.select(
            db.invoices,
          )..where((i) => i.id.equals(invoiceId))).getSingle();
          expect(invoice.type, 'cash');
          expect(invoice.status, 'active');
          expect(invoice.subtotal, 200);
          expect(invoice.discount, 0);
          expect(invoice.total, 200);
          expect(invoice.paid, 200);
          expect(invoice.remaining, 0);

          // Assert: invoice items inserted
          final items = await (db.select(
            db.invoiceItems,
          )..where((it) => it.invoiceId.equals(invoiceId))).get();
          expect(items.length, 1);
          expect(items.first.productId, productId);
          expect(items.first.serialId, serialId);
          expect(items.first.price, 200);
          expect(items.first.total, 200);

          // Assert: serial set to 'sold'
          final serial = await db.serialsDao.findById(serialId);
          expect(serial!.status, 'sold');
          expect(serial.invoiceId, invoiceId);
          expect(serial.saleDate, isNotNull);

          // Assert: stock movement recorded
          final movements = await (db.select(
            db.stockMovements,
          )..where((m) => m.serialId.equals(serialId))).get();
          expect(movements.length, 1);
          expect(movements.first.type, 'sale');
          expect(movements.first.productId, productId);

          // Assert: cash transaction (income) recorded
          final transactions = await db.select(db.cashTransactions).get();
          expect(transactions.length, 1);
          expect(transactions.first.type, 'income');
          expect(transactions.first.amount, 200);
        },
      );

      test('creates invoice with discount applied correctly', () async {
        final productId = await insertTestProduct(db, cashPrice: 300);
        final serialId = await insertTestSerial(db, productId);

        final invoiceId = await salesDao.createSale(
          isInstallment: false,
          discount: 50,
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

        final invoice = await (db.select(
          db.invoices,
        )..where((i) => i.id.equals(invoiceId))).getSingle();
        expect(invoice.subtotal, 300);
        expect(invoice.discount, 50);
        expect(invoice.total, 250);
        expect(invoice.paid, 250);
      });
    });

    group('createSale - installment invoice', () {
      test(
        'creates installment contract with correct installments and down payment',
        () async {
          // Arrange
          final productId = await insertTestProduct(
            db,
            cashPrice: 200,
            installmentPrice: 250,
          );
          final serialId = await insertTestSerial(db, productId);
          final customerId = await insertTestCustomer(db);

          final lines = [
            SaleLine(
              serialId: serialId,
              productId: productId,
              price: 250,
              warrantyMonths: 12,
            ),
          ];

          // Act
          final invoiceId = await salesDao.createSale(
            customerId: customerId,
            isInstallment: true,
            discount: 0,
            downPayment: 50,
            installmentCount: 4,
            lines: lines,
          );

          // Assert: invoice created
          final invoice = await (db.select(
            db.invoices,
          )..where((i) => i.id.equals(invoiceId))).getSingle();
          expect(invoice.type, 'installment');
          expect(invoice.status, 'active');
          expect(invoice.subtotal, 250);
          expect(invoice.total, 250);
          expect(invoice.paid, 50); // down payment
          expect(invoice.remaining, 200);

          // Assert: installment contract created
          final contracts = await (db.select(
            db.installmentContracts,
          )..where((c) => c.invoiceId.equals(invoiceId))).get();
          expect(contracts.length, 1);
          final contract = contracts.first;
          expect(contract.customerId, customerId);
          expect(contract.downPayment, 50);
          expect(contract.remainingAmount, 200);
          expect(contract.installmentCount, 4);
          expect(contract.status, 'active');

          // Assert: installments generated with correct amounts
          final installments =
              await (db.select(db.installments)
                    ..where((i) => i.contractId.equals(contract.id))
                    ..orderBy([(i) => OrderingTerm.asc(i.installmentNumber)]))
                  .get();
          expect(installments.length, 4);
          for (var idx = 0; idx < installments.length; idx++) {
            expect(installments[idx].installmentNumber, idx + 1);
            expect(installments[idx].amount, 50); // 200 / 4
            expect(installments[idx].paidAmount, 0);
            expect(installments[idx].status, 'pending');
          }

          // Assert: down payment recorded as cash transaction (income)
          final transactions = await db.select(db.cashTransactions).get();
          expect(transactions.length, 1);
          expect(transactions.first.type, 'income');
          expect(transactions.first.amount, 50);
        },
      );
    });

    group('createSale - error cases', () {
      test('throws exception when lines is empty', () async {
        expect(
          () => salesDao.createSale(
            isInstallment: false,
            discount: 0,
            downPayment: 0,
            installmentCount: 0,
            lines: [],
          ),
          throwsA(isA<Exception>()),
        );
      });

      test(
        'throws exception when serial is not available (already sold)',
        () async {
          final productId = await insertTestProduct(db);
          final serialId = await insertTestSerial(
            db,
            productId,
            status: 'sold',
          );

          expect(
            () => salesDao.createSale(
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
            ),
            throwsA(isA<Exception>()),
          );
        },
      );

      test('throws exception when installment sale has no customer', () async {
        final productId = await insertTestProduct(db);
        final serialId = await insertTestSerial(db, productId);

        expect(
          () => salesDao.createSale(
            isInstallment: true,
            discount: 0,
            downPayment: 50,
            installmentCount: 3,
            lines: [
              SaleLine(
                serialId: serialId,
                productId: productId,
                price: 250,
                warrantyMonths: 0,
              ),
            ],
          ),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('nextInvoiceNumber', () {
      test('returns INV-000001 when no invoices exist', () async {
        final number = await salesDao.nextInvoiceNumber();
        expect(number, 'INV-000001');
      });

      test('returns sequential numbering after invoices exist', () async {
        // Insert first invoice
        await db
            .into(db.invoices)
            .insert(
              InvoicesCompanion.insert(
                invoiceNumber: 'INV-000001',
                type: 'cash',
              ),
            );
        final number = await salesDao.nextInvoiceNumber();
        expect(number, 'INV-000002');
      });

      test('returns next number after multiple invoices', () async {
        for (var i = 1; i <= 5; i++) {
          await db
              .into(db.invoices)
              .insert(
                InvoicesCompanion.insert(
                  invoiceNumber: 'INV-${i.toString().padLeft(6, '0')}',
                  type: 'cash',
                ),
              );
        }
        final number = await salesDao.nextInvoiceNumber();
        expect(number, 'INV-000006');
      });
    });
  });
}
