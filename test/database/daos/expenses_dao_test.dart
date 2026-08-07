import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/expenses_dao.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import '../../helpers/test_database.dart';

void main() {
  group('ExpensesDao Tests', () {
    late AppDatabase db;
    late ExpensesDao expensesDao;

    setUp(() {
      db = createTestDatabase();
      expensesDao = db.expensesDao;
    });

    tearDown(() async {
      await db.close();
    });

    test('addCategory and categoriesList lifecycle', () async {
      final catId = await expensesDao.addCategory('Rent & Electricity');

      expect(catId, greaterThan(0));

      final categories = await expensesDao.categoriesList();
      expect(categories.length, equals(1));
      expect(categories.first.name, equals('Rent & Electricity'));
    });

    test('add and list query filter', () async {
      final catId = await expensesDao.addCategory('Office Supplies');

      final expId = await expensesDao.add(
        ExpensesCompanion.insert(
          code: 'EXP-001',
          categoryId: Value(catId),
          amount: 250.0,
          date: Value(DateTime.now()),
          notes: const Value('Stationery items'),
        ),
      );

      expect(expId, greaterThan(0));

      final list = await expensesDao.list();
      expect(list.length, equals(1));
      expect(list.first.amount, equals(250.0));
      expect(list.first.categoryName, equals('Office Supplies'));
    });

    test('archive should soft delete expense record', () async {
      final catId = await expensesDao.addCategory('Misc');

      final expId = await expensesDao.add(
        ExpensesCompanion.insert(
          code: 'EXP-002',
          categoryId: Value(catId),
          amount: 100.0,
          date: Value(DateTime.now()),
        ),
      );

      await expensesDao.archive(expId);

      final list = await expensesDao.list();
      expect(list.isEmpty, isTrue);
    });
  });
}
