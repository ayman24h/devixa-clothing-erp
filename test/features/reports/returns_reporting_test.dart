import 'package:devixa_erp_system/database/app_database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('returns in reports', () {
    test(
      'profit report subtracts approved returns from revenue and cogs',
      () async {
        final executor = NativeDatabase.memory();
        final db = AppDatabase.forTesting(DatabaseConnection(executor));

        try {
          final productId = await db
              .into(db.products)
              .insert(
                ProductsCompanion.insert(
                  name: 'منتج اختبار',
                  code: 'P001',
                  purchasePrice: const Value(60),
                  cashPrice: const Value(100),
                  installmentPrice: const Value(100),
                  categoryId: const Value(null),
                  brandId: const Value(null),
                  description: const Value(null),
                  warrantyMonths: const Value(0),
                  minStock: const Value(0),
                  status: const Value('active'),
                  createdAt: Value(DateTime.now()),
                  updatedAt: const Value(null),
                  deletedAt: const Value(null),
                ),
              );

          final invoiceId = await db
              .into(db.invoices)
              .insert(
                InvoicesCompanion.insert(
                  invoiceNumber: 'INV-001',
                  customerId: const Value(null),
                  branchId: const Value(null),
                  employeeId: const Value(null),
                  type: 'cash',
                  subtotal: const Value(100),
                  discount: const Value(0),
                  paid: const Value(100),
                  remaining: const Value(0),
                  total: const Value(100),
                  notes: const Value(null),
                  status: const Value('active'),
                  updatedBy: const Value(null),
                  createdAt: Value(DateTime.now()),
                  updatedAt: const Value(null),
                  deletedAt: const Value(null),
                ),
              );

          await db
              .into(db.invoiceItems)
              .insert(
                InvoiceItemsCompanion.insert(
                  invoiceId: invoiceId,
                  productId: productId,
                  price: 100,
                  quantity: const Value(1),
                  discount: const Value(0),
                  total: 100,
                  serialId: const Value(null),
                ),
              );

          final returnId = await db
              .into(db.returns)
              .insert(
                ReturnsCompanion.insert(
                  returnNumber: 'RET-001',
                  invoiceId: invoiceId,
                  customerId: const Value(null),
                  returnDate: Value(DateTime.now()),
                  reason: const Value('اختبار'),
                  employeeId: const Value(null),
                  status: const Value('approved'),
                  approvedBy: const Value(null),
                  approvedAt: Value(DateTime.now()),
                ),
              );

          await db
              .into(db.returnItems)
              .insert(
                ReturnItemsCompanion.insert(
                  returnId: returnId,
                  productId: productId,
                  serialId: const Value(null),
                  reason: const Value('اختبار'),
                  condition: const Value('جيد'),
                ),
              );

          final report = await db.reportsDao.profitReport();

          expect(report.returnAmount, 100);
          expect(report.revenue, 0);
          expect(report.cogs, 0);
          expect(report.netProfit, 0);
        } finally {
          await db.close();
        }
      },
    );
  });
}
