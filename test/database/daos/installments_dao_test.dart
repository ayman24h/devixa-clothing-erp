import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/installments_dao.dart';
import 'package:devixa_erp_system/database/daos/sales_dao.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  group('InstallmentsDao', () {
    late AppDatabase db;
    late InstallmentsDao installmentsDao;
    late SalesDao salesDao;

    setUp(() {
      db = createTestDatabase();
      installmentsDao = db.installmentsDao;
      salesDao = db.salesDao;
    });

    tearDown(() async => await db.close());

    /// Helper: create an installment sale and return the contract ID + installments.
    Future<({int contractId, List<Installment> installments})>
    createInstallmentSale({
      double price = 300,
      double downPayment = 100,
      int installmentCount = 2,
    }) async {
      final productId = await insertTestProduct(
        db,
        purchasePrice: 100,
        cashPrice: 200,
        installmentPrice: price,
      );
      final serialId = await insertTestSerial(db, productId);
      final customerId = await insertTestCustomer(db);

      final invoiceId = await salesDao.createSale(
        customerId: customerId,
        isInstallment: true,
        discount: 0,
        downPayment: downPayment,
        installmentCount: installmentCount,
        lines: [
          SaleLine(
            serialId: serialId,
            productId: productId,
            price: price,
            warrantyMonths: 0,
          ),
        ],
      );

      final contract = await (db.select(
        db.installmentContracts,
      )..where((c) => c.invoiceId.equals(invoiceId))).getSingle();
      final installments =
          await (db.select(db.installments)
                ..where((i) => i.contractId.equals(contract.id))
                ..orderBy([(i) => OrderingTerm.asc(i.installmentNumber)]))
              .get();

      return (contractId: contract.id, installments: installments);
    }

    group('receivePayment - partial', () {
      test('updates paidAmount and keeps status as pending', () async {
        final setup = await createInstallmentSale(
          price: 300,
          downPayment: 100,
          installmentCount: 2,
        );
        final firstInstallment = setup.installments.first;

        // Partial payment: amount is 50, installment amount is 100
        await installmentsDao.receivePayment(
          installmentId: firstInstallment.id,
          amount: 50,
        );

        final updated = await (db.select(
          db.installments,
        )..where((i) => i.id.equals(firstInstallment.id))).getSingle();
        expect(updated.paidAmount, 50);
        expect(updated.status, 'pending');
        expect(updated.paymentDate, isNull);
      });
    });

    group('receivePayment - full', () {
      test('changes status to paid and sets paymentDate', () async {
        final setup = await createInstallmentSale(
          price: 300,
          downPayment: 100,
          installmentCount: 2,
        );
        final firstInstallment = setup.installments.first;
        final installmentAmount = firstInstallment.amount;

        await installmentsDao.receivePayment(
          installmentId: firstInstallment.id,
          amount: installmentAmount,
        );

        final updated = await (db.select(
          db.installments,
        )..where((i) => i.id.equals(firstInstallment.id))).getSingle();
        expect(updated.paidAmount, installmentAmount);
        expect(updated.status, 'paid');
        expect(updated.paymentDate, isNotNull);
      });
    });

    group('receivePayment - overpayment', () {
      test('distributes excess to remaining installments', () async {
        final setup = await createInstallmentSale(
          price: 300,
          downPayment: 100,
          installmentCount: 2,
        );
        final firstInstallment = setup.installments.first;
        final secondInstallment = setup.installments.last;
        final installmentAmount = firstInstallment.amount; // 100

        // Overpay: pay 150 for a 100 installment → 50 excess
        await installmentsDao.receivePayment(
          installmentId: firstInstallment.id,
          amount: 150,
        );

        // First installment should be fully paid
        final firstUpdated = await (db.select(
          db.installments,
        )..where((i) => i.id.equals(firstInstallment.id))).getSingle();
        expect(firstUpdated.status, 'paid');
        expect(firstUpdated.paidAmount, installmentAmount);

        // Second installment should have reduced amount (rescheduled)
        // Original remaining: 100, excess: 50 → new balance: 50
        // New amount = paidAmount(0) + share(50) = 50
        final secondUpdated = await (db.select(
          db.installments,
        )..where((i) => i.id.equals(secondInstallment.id))).getSingle();
        expect(secondUpdated.amount, lessThan(installmentAmount));
        expect(secondUpdated.status, 'pending');
      });
    });

    group('receivePayment - error cases', () {
      test('throws exception when installment is already paid', () async {
        final setup = await createInstallmentSale(
          price: 300,
          downPayment: 100,
          installmentCount: 2,
        );
        final firstInstallment = setup.installments.first;

        // Full payment
        await installmentsDao.receivePayment(
          installmentId: firstInstallment.id,
          amount: firstInstallment.amount,
        );

        // Second payment on same installment should throw
        expect(
          () => installmentsDao.receivePayment(
            installmentId: firstInstallment.id,
            amount: 50,
          ),
          throwsA(isA<Exception>()),
        );
      });

      test('throws exception when amount is zero', () async {
        final setup = await createInstallmentSale();
        final firstInstallment = setup.installments.first;

        expect(
          () => installmentsDao.receivePayment(
            installmentId: firstInstallment.id,
            amount: 0,
          ),
          throwsA(isA<Exception>()),
        );
      });

      test('throws exception when amount is negative', () async {
        final setup = await createInstallmentSale();
        final firstInstallment = setup.installments.first;

        expect(
          () => installmentsDao.receivePayment(
            installmentId: firstInstallment.id,
            amount: -50,
          ),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('contractSchedule', () {
      test(
        'returns installments ordered by installmentNumber with correct data',
        () async {
          final setup = await createInstallmentSale(
            price: 400,
            downPayment: 100,
            installmentCount: 3,
          );

          final schedule = await installmentsDao.contractSchedule(
            setup.contractId,
          );

          expect(schedule.length, 3);
          // Verify ordering
          for (var idx = 0; idx < schedule.length; idx++) {
            expect(schedule[idx].installmentNumber, idx + 1);
          }
          // Verify amounts are equal (100 each = 300/3)
          for (final s in schedule) {
            expect(s.amount, 100);
            expect(s.paidAmount, 0);
            expect(s.status, 'pending');
            expect(s.paymentDate, isNull);
          }
          // Verify due dates are ascending
          for (var i = 1; i < schedule.length; i++) {
            expect(
              schedule[i].dueDate.isAfter(schedule[i - 1].dueDate),
              isTrue,
            );
          }
        },
      );
    });
  });
}
