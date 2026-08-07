import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart' hide Expense;
import 'package:devixa_erp_system/features/expenses/data/repository_impl/expenses_repository_impl.dart';
import 'package:devixa_erp_system/features/expenses/domain/entities/expense.dart';
import '../../../helpers/test_database.dart';

void main() {
  group('ExpensesRepositoryImpl Tests', () {
    late AppDatabase db;
    late ExpensesRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = ExpensesRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('addCategory and getCategories', () async {
      final catResult = await repo.addCategory('Internet & Telecom');
      expect(catResult, greaterThan(0));

      final categories = await repo.getCategories();
      expect(categories.length, equals(1));
      expect(categories.first.name, equals('Internet & Telecom'));
    });

    test('addExpense and getExpenses', () async {
      final catId = await repo.addCategory('Maintenance');

      final expense = Expense(
        categoryId: catId,
        amount: 350.0,
        date: DateTime.now(),
        notes: 'AC repair',
      );

      final expResult = await repo.addExpense(expense);
      expect(expResult, isA<Success<int>>());
      final expId = (expResult as Success<int>).data;
      expect(expId, greaterThan(0));

      final listResult = await repo.getExpenses();
      expect(listResult, isA<Success<List<ExpenseListEntry>>>());
      final list = (listResult as Success<List<ExpenseListEntry>>).data;
      expect(list.length, equals(1));
      expect(list.first.amount, equals(350.0));
    });
  });
}
