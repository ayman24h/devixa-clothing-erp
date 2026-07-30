import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/returns_dao.dart';
import 'package:devixa_erp_system/database/daos/sales_dao.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  group('ReturnsDao', () {
    late AppDatabase db;
    late ReturnsDao returnsDao;
    late SalesDao salesDao;

    setUp(() {
      db = createTestDatabase();
      returnsDao = db.returnsDao;
      salesDao = db.salesDao;
    });

    tearDown(() async => await db.close());

    /// Helper: create a cash sale and return the invoice ID + serial ID.
    Future<({int invoiceId, int serialId, int productId})>
    createCashSale() async {
      final productId = await insertTestProduct(
        db,
        name: 'Phone',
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
      return (invoiceId: invoiceId, serialId: serialId, productId: productId);
    }

    group('createReturn', () {
      test(
        'creates return with pending status, inserts return items, and sets serial to returned',
        () async {
          final sale = await createCashSale();

          // Get the invoice item to know the invoiceItemId
          final items = await (db.select(
            db.invoiceItems,
          )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
          final invoiceItemId = items.first.id;

          final returnId = await returnsDao.createReturn(
            invoiceId: sale.invoiceId,
            reason: 'Defective product',
            selectedItems: [
              (
                invoiceItemId: invoiceItemId,
                serialId: sale.serialId,
                productId: sale.productId,
                itemReason: 'Not working',
                condition: 'good',
              ),
            ],
          );

          // Assert: return created with pending status
          final ret = await (db.select(
            db.returns,
          )..where((r) => r.id.equals(returnId))).getSingle();
          expect(ret.status, 'pending');
          expect(ret.invoiceId, sale.invoiceId);
          expect(ret.reason, 'Defective product');

          // Assert: return items inserted
          final returnItems = await (db.select(
            db.returnItems,
          )..where((ri) => ri.returnId.equals(returnId))).get();
          expect(returnItems.length, 1);
          expect(returnItems.first.serialId, sale.serialId);
          expect(returnItems.first.productId, sale.productId);
          expect(returnItems.first.condition, 'good');

          // Assert: serial set to 'returned'
          final serial = await db.serialsDao.findById(sale.serialId);
          expect(serial!.status, 'returned');
        },
      );

      test('throws exception when serial is already returned', () async {
        final sale = await createCashSale();
        final items = await (db.select(
          db.invoiceItems,
        )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
        final invoiceItemId = items.first.id;

        // First return
        await returnsDao.createReturn(
          invoiceId: sale.invoiceId,
          selectedItems: [
            (
              invoiceItemId: invoiceItemId,
              serialId: sale.serialId,
              productId: sale.productId,
              itemReason: null,
              condition: 'good',
            ),
          ],
        );

        // Second return for the same serial should throw
        expect(
          () => returnsDao.createReturn(
            invoiceId: sale.invoiceId,
            selectedItems: [
              (
                invoiceItemId: invoiceItemId,
                serialId: sale.serialId,
                productId: sale.productId,
                itemReason: null,
                condition: 'good',
              ),
            ],
          ),
          throwsA(isA<Exception>()),
        );
      });

      test('throws exception when invoice is not active (cancelled)', () async {
        final sale = await createCashSale();
        final items = await (db.select(
          db.invoiceItems,
        )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
        final invoiceItemId = items.first.id;

        // Cancel the invoice
        await db.invoicesDao.cancelInvoice(sale.invoiceId);

        expect(
          () => returnsDao.createReturn(
            invoiceId: sale.invoiceId,
            selectedItems: [
              (
                invoiceItemId: invoiceItemId,
                serialId: sale.serialId,
                productId: sale.productId,
                itemReason: null,
                condition: 'good',
              ),
            ],
          ),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('approveReturn', () {
      test(
        'changes status to approved, sets serials to available, and records cash refund',
        () async {
          final sale = await createCashSale();
          final items = await (db.select(
            db.invoiceItems,
          )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
          final invoiceItemId = items.first.id;

          final returnId = await returnsDao.createReturn(
            invoiceId: sale.invoiceId,
            selectedItems: [
              (
                invoiceItemId: invoiceItemId,
                serialId: sale.serialId,
                productId: sale.productId,
                itemReason: 'Defective',
                condition: 'good',
              ),
            ],
          );

          await returnsDao.approveReturn(returnId);

          // Assert: status changed to approved
          final ret = await (db.select(
            db.returns,
          )..where((r) => r.id.equals(returnId))).getSingle();
          expect(ret.status, 'approved');
          expect(ret.approvedAt, isNotNull);

          // Assert: serial set to 'available' (condition was 'good')
          final serial = await db.serialsDao.findById(sale.serialId);
          expect(serial!.status, 'available');
          expect(serial.saleDate, isNull);
          expect(serial.invoiceId, isNull);

          // Assert: cash transaction (refund) recorded
          final transactions = await db.select(db.cashTransactions).get();
          final refundTxn = transactions
              .where((t) => t.type == 'refund')
              .toList();
          expect(refundTxn.length, 1);
          expect(refundTxn.first.amount, 200); // original item price
        },
      );

      test('sets serial to damaged when condition is damaged', () async {
        final sale = await createCashSale();
        final items = await (db.select(
          db.invoiceItems,
        )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
        final invoiceItemId = items.first.id;

        final returnId = await returnsDao.createReturn(
          invoiceId: sale.invoiceId,
          selectedItems: [
            (
              invoiceItemId: invoiceItemId,
              serialId: sale.serialId,
              productId: sale.productId,
              itemReason: 'Broken',
              condition: 'damaged',
            ),
          ],
        );

        await returnsDao.approveReturn(returnId);

        final serial = await db.serialsDao.findById(sale.serialId);
        expect(serial!.status, 'damaged');
      });

      test('sets serial to lost when condition is lost', () async {
        final sale = await createCashSale();
        final items = await (db.select(
          db.invoiceItems,
        )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
        final invoiceItemId = items.first.id;

        final returnId = await returnsDao.createReturn(
          invoiceId: sale.invoiceId,
          selectedItems: [
            (
              invoiceItemId: invoiceItemId,
              serialId: sale.serialId,
              productId: sale.productId,
              itemReason: 'Lost in transit',
              condition: 'lost',
            ),
          ],
        );

        await returnsDao.approveReturn(returnId);

        final serial = await db.serialsDao.findById(sale.serialId);
        expect(serial!.status, 'lost');
      });

      test(
        'throws exception when return is not pending (already approved)',
        () async {
          final sale = await createCashSale();
          final items = await (db.select(
            db.invoiceItems,
          )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
          final invoiceItemId = items.first.id;

          final returnId = await returnsDao.createReturn(
            invoiceId: sale.invoiceId,
            selectedItems: [
              (
                invoiceItemId: invoiceItemId,
                serialId: sale.serialId,
                productId: sale.productId,
                itemReason: null,
                condition: 'good',
              ),
            ],
          );

          await returnsDao.approveReturn(returnId);

          // Second approval should throw
          expect(
            () => returnsDao.approveReturn(returnId),
            throwsA(isA<Exception>()),
          );
        },
      );
    });

    group('rejectReturn', () {
      test('changes status to rejected and reverts serials to sold', () async {
        final sale = await createCashSale();
        final items = await (db.select(
          db.invoiceItems,
        )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
        final invoiceItemId = items.first.id;

        final returnId = await returnsDao.createReturn(
          invoiceId: sale.invoiceId,
          selectedItems: [
            (
              invoiceItemId: invoiceItemId,
              serialId: sale.serialId,
              productId: sale.productId,
              itemReason: null,
              condition: 'good',
            ),
          ],
        );

        // Serial should be 'returned' at this point
        var serial = await db.serialsDao.findById(sale.serialId);
        expect(serial!.status, 'returned');

        await returnsDao.rejectReturn(returnId);

        // Assert: status changed to rejected
        final ret = await (db.select(
          db.returns,
        )..where((r) => r.id.equals(returnId))).getSingle();
        expect(ret.status, 'rejected');

        // Assert: serial reverted to 'sold'
        serial = await db.serialsDao.findById(sale.serialId);
        expect(serial!.status, 'sold');
      });

      test(
        'throws exception when return is not pending (already rejected)',
        () async {
          final sale = await createCashSale();
          final items = await (db.select(
            db.invoiceItems,
          )..where((it) => it.invoiceId.equals(sale.invoiceId))).get();
          final invoiceItemId = items.first.id;

          final returnId = await returnsDao.createReturn(
            invoiceId: sale.invoiceId,
            selectedItems: [
              (
                invoiceItemId: invoiceItemId,
                serialId: sale.serialId,
                productId: sale.productId,
                itemReason: null,
                condition: 'good',
              ),
            ],
          );

          await returnsDao.rejectReturn(returnId);

          expect(
            () => returnsDao.rejectReturn(returnId),
            throwsA(isA<Exception>()),
          );
        },
      );
    });
  });
}
