import 'package:devixa_erp_system/core/errors/failures.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/sales_dao.dart';
import 'package:devixa_erp_system/features/returns/data/repository_impl/returns_repository_impl.dart';
import 'package:devixa_erp_system/features/returns/domain/entities/return_entity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_database.dart';

void main() {
  group('ReturnsRepositoryImpl', () {
    late AppDatabase db;
    late ReturnsRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = ReturnsRepositoryImpl(db);
    });

    tearDown(() async => await db.close());

    /// Helper: create a cash sale and return invoice/serial/product IDs.
    Future<({int invoiceId, int serialId, int productId, int invoiceItemId})>
    createCashSale({
      String serialNumber = 'SN-RET',
      String barcode = 'BC-RET',
      int? customerId,
      int? employeeId,
    }) async {
      final productId = await insertTestProduct(
        db,
        name: 'Phone',
        purchasePrice: 100,
        cashPrice: 200,
      );
      final serialId = await insertTestSerial(
        db,
        productId,
        serialNumber: serialNumber,
        barcode: barcode,
      );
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
            price: 200,
            warrantyMonths: 12,
          ),
        ],
      );
      final items = await (db.select(
        db.invoiceItems,
      )..where((it) => it.invoiceId.equals(invoiceId))).get();
      return (
        invoiceId: invoiceId,
        serialId: serialId,
        productId: productId,
        invoiceItemId: items.first.id,
      );
    }

    /// Helper: create a return and return its ID.
    Future<int> createReturn(
      int invoiceId,
      int serialId,
      int productId,
      int invoiceItemId,
    ) async {
      final result = await repo.createReturn(
        ReturnCreateInput(
          invoiceId: invoiceId,
          reason: 'Defective product',
          selectedItems: [
            ReturnSelectedItem(
              invoiceItemId: invoiceItemId,
              serialId: serialId,
              productId: productId,
              productName: 'Phone',
              itemReason: 'Not working',
              condition: 'good',
              serialNumber: '',
            ),
          ],
        ),
      );
      return (result as Success<int>).data;
    }

    group('getReturns', () {
      test('returns Success with list of returns', () async {
        // Arrange
        final sale = await createCashSale();
        await createReturn(
          sale.invoiceId,
          sale.serialId,
          sale.productId,
          sale.invoiceItemId,
        );

        // Act
        final result = await repo.getReturns();

        // Assert
        expect(result.isSuccess, true);
        final list = (result as Success<List<ReturnListEntry>>).data;
        expect(list.length, 1);
        expect(list.first.invoiceId, sale.invoiceId);
        expect(list.first.status, 'pending');
        expect(list.first.itemsCount, 1);
      });

      test('returns Success with empty list when no returns exist', () async {
        final result = await repo.getReturns();

        expect(result.isSuccess, true);
        final list = (result as Success<List<ReturnListEntry>>).data;
        expect(list, isEmpty);
      });
    });

    group('getDetails', () {
      test('returns Success with return details', () async {
        // Arrange
        final sale = await createCashSale();
        final returnId = await createReturn(
          sale.invoiceId,
          sale.serialId,
          sale.productId,
          sale.invoiceItemId,
        );

        // Act
        final result = await repo.getDetails(returnId);

        // Assert
        expect(result.isSuccess, true);
        final details = (result as Success<ReturnDetails>).data;
        expect(details.id, returnId);
        expect(details.invoiceId, sale.invoiceId);
        expect(details.status, 'pending');
        expect(details.items.length, 1);
        expect(details.items.first.productId, sale.productId);
        expect(details.items.first.serialId, sale.serialId);
      });

      test('returns Error(NotFoundFailure) with non-existent ID', () async {
        // Act
        final result = await repo.getDetails(99999);

        // Assert
        expect(result.isSuccess, false);
        final error = result as Error<ReturnDetails>;
        expect(error.failure, isA<NotFoundFailure>());
      });
    });

    group('getInvoiceItemsForReturn', () {
      test('returns Success with items for an existing invoice', () async {
        // Arrange
        final sale = await createCashSale();

        // Act
        final result = await repo.getInvoiceItemsForReturn(sale.invoiceId);

        // Assert
        expect(result.isSuccess, true);
        final items = (result as Success<List<InvoiceItemForReturn>>).data;
        expect(items.length, 1);
        expect(items.first.productId, sale.productId);
        expect(items.first.serialId, sale.serialId);
        expect(items.first.price, 200);
        expect(items.first.alreadyReturned, false);
      });

      test(
        'returns Success with empty list for invoice with no items',
        () async {
          // Arrange: insert an invoice with no items
          final invoiceId = await db
              .into(db.invoices)
              .insert(
                InvoicesCompanion.insert(
                  invoiceNumber: 'INV-EMPTY',
                  type: 'cash',
                ),
              );

          // Act
          final result = await repo.getInvoiceItemsForReturn(invoiceId);

          // Assert
          expect(result.isSuccess, true);
          final items = (result as Success<List<InvoiceItemForReturn>>).data;
          expect(items, isEmpty);
        },
      );
    });

    group('searchInvoices', () {
      test('returns Success with matching invoices', () async {
        // Arrange
        final customerId = await insertTestCustomer(db, name: 'John Doe');
        final sale = await createCashSale(customerId: customerId);

        // Act
        final result = await repo.searchInvoices('John');

        // Assert
        expect(result.isSuccess, true);
        final invoices = (result as Success<List<InvoiceSearchEntry>>).data;
        expect(invoices.length, 1);
        expect(invoices.first.id, sale.invoiceId);
        expect(invoices.first.customerName, 'John Doe');
      });

      test(
        'returns Success with matching invoices by invoice number',
        () async {
          // Arrange
          final sale = await createCashSale();

          // Get the invoice number
          final invoice = await (db.select(
            db.invoices,
          )..where((i) => i.id.equals(sale.invoiceId))).getSingle();

          // Act
          final result = await repo.searchInvoices(invoice.invoiceNumber);

          // Assert
          expect(result.isSuccess, true);
          final invoices = (result as Success<List<InvoiceSearchEntry>>).data;
          expect(invoices.length, 1);
          expect(invoices.first.id, sale.invoiceId);
        },
      );

      test('returns Success with empty list for empty query', () async {
        // Arrange
        await createCashSale();

        // Act
        final result = await repo.searchInvoices('');

        // Assert
        expect(result.isSuccess, true);
        final invoices = (result as Success<List<InvoiceSearchEntry>>).data;
        expect(invoices, isEmpty);
      });

      test(
        'returns Success with empty list for whitespace-only query',
        () async {
          // Arrange
          await createCashSale();

          // Act
          final result = await repo.searchInvoices('   ');

          // Assert
          expect(result.isSuccess, true);
          final invoices = (result as Success<List<InvoiceSearchEntry>>).data;
          expect(invoices, isEmpty);
        },
      );
    });

    group('createReturn', () {
      test('returns Success with return ID', () async {
        // Arrange
        final sale = await createCashSale();

        // Act
        final result = await repo.createReturn(
          ReturnCreateInput(
            invoiceId: sale.invoiceId,
            reason: 'Defective product',
            selectedItems: [
              ReturnSelectedItem(
                invoiceItemId: sale.invoiceItemId,
                serialId: sale.serialId,
                productId: sale.productId,
                productName: 'Phone',
                itemReason: 'Not working',
                condition: 'good',
                serialNumber: '',
              ),
            ],
          ),
        );

        // Assert
        expect(result.isSuccess, true);
        final returnId = (result as Success<int>).data;
        expect(returnId, greaterThan(0));

        // Verify return was created in DB
        final ret = await (db.select(
          db.returns,
        )..where((r) => r.id.equals(returnId))).getSingle();
        expect(ret.status, 'pending');
        expect(ret.invoiceId, sale.invoiceId);
      });

      test(
        'returns Error(BusinessRuleFailure) with invalid invoice ID',
        () async {
          // Arrange: use a non-existent invoice ID
          final productId = await insertTestProduct(db);
          final serialId = await insertTestSerial(db, productId);

          // Act
          final result = await repo.createReturn(
            ReturnCreateInput(
              invoiceId: 99999,
              selectedItems: [
                ReturnSelectedItem(
                  invoiceItemId: 1,
                  serialId: serialId,
                  productId: productId,
                  productName: 'Phone',
                  serialNumber: '',
                ),
              ],
            ),
          );

          // Assert
          expect(result.isSuccess, false);
          final error = result as Error<int>;
          expect(error.failure, isA<BusinessRuleFailure>());
        },
      );

      test(
        'returns Error(BusinessRuleFailure) with empty selected items',
        () async {
          // Arrange
          final sale = await createCashSale();

          // Act
          final result = await repo.createReturn(
            ReturnCreateInput(invoiceId: sale.invoiceId, selectedItems: []),
          );

          // Assert
          expect(result.isSuccess, false);
          final error = result as Error<int>;
          expect(error.failure, isA<BusinessRuleFailure>());
        },
      );
    });

    group('approveReturn', () {
      test('returns Success(true) for a pending return', () async {
        // Arrange
        final sale = await createCashSale();
        final returnId = await createReturn(
          sale.invoiceId,
          sale.serialId,
          sale.productId,
          sale.invoiceItemId,
        );

        // Act
        final result = await repo.approveReturn(returnId);

        // Assert
        expect(result.isSuccess, true);
        expect((result as Success<bool>).data, true);

        // Verify status changed in DB
        final ret = await (db.select(
          db.returns,
        )..where((r) => r.id.equals(returnId))).getSingle();
        expect(ret.status, 'approved');
      });

      test(
        'returns Error(BusinessRuleFailure) for non-pending return',
        () async {
          // Arrange
          final sale = await createCashSale();
          final returnId = await createReturn(
            sale.invoiceId,
            sale.serialId,
            sale.productId,
            sale.invoiceItemId,
          );
          await repo.approveReturn(returnId); // already approved

          // Act
          final result = await repo.approveReturn(returnId);

          // Assert
          expect(result.isSuccess, false);
          expect((result as Error<bool>).failure, isA<BusinessRuleFailure>());
        },
      );
    });

    group('rejectReturn', () {
      test('returns Success(true) for a pending return', () async {
        // Arrange
        final sale = await createCashSale();
        final returnId = await createReturn(
          sale.invoiceId,
          sale.serialId,
          sale.productId,
          sale.invoiceItemId,
        );

        // Act
        final result = await repo.rejectReturn(returnId);

        // Assert
        expect(result.isSuccess, true);
        expect((result as Success<bool>).data, true);

        // Verify status changed in DB
        final ret = await (db.select(
          db.returns,
        )..where((r) => r.id.equals(returnId))).getSingle();
        expect(ret.status, 'rejected');
      });

      test(
        'returns Error(BusinessRuleFailure) for non-pending return',
        () async {
          // Arrange
          final sale = await createCashSale();
          final returnId = await createReturn(
            sale.invoiceId,
            sale.serialId,
            sale.productId,
            sale.invoiceItemId,
          );
          await repo.rejectReturn(returnId); // already rejected

          // Act
          final result = await repo.rejectReturn(returnId);

          // Assert
          expect(result.isSuccess, false);
          expect((result as Error<bool>).failure, isA<BusinessRuleFailure>());
        },
      );
    });
  });
}
