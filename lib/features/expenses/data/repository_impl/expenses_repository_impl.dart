import 'package:drift/drift.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/expense.dart';
import '../../domain/repositories/expenses_repository.dart';

class ExpensesRepositoryImpl implements ExpensesRepository {
  ExpensesRepositoryImpl(this._db);
  final db.AppDatabase _db;

  @override
  Future<Result<List<ExpenseListEntry>>> getExpenses({
    String? search,
    int? categoryId,
    DateTime? dateFrom,
    DateTime? dateTo,
    int? employeeId,
    int? branchId,
  }) async {
    try {
      final rows = await _db.expensesDao.list(
        search: search,
        categoryId: categoryId,
        dateFrom: dateFrom,
        dateTo: dateTo,
        employeeId: employeeId,
        branchId: branchId,
      );
      return Success(
        rows
            .map((r) => ExpenseListEntry(
                  id: r.id,
                  code: r.code,
                  categoryName: r.categoryName,
                  amount: r.amount,
                  date: r.date,
                  employeeName: r.employeeName,
                  notes: r.notes,
                  status: r.status,
                ))
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل المصروفات: $e'));
    }
  }

  @override
  Future<Result<Expense>> getExpense(int id) async {
    try {
      final e = await _db.expensesDao.findById(id);
      if (e == null) return const Error(NotFoundFailure('المصروف غير موجود'));
      return Success(Expense(
        id: e.id,
        code: e.code,
        categoryId: e.categoryId,
        amount: e.amount,
        date: e.date,
        employeeId: e.employeeId,
        branchId: e.branchId,
        notes: e.notes,
      ));
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل المصروف: $e'));
    }
  }

  @override
  Future<String> nextCode() => _db.expensesDao.nextCode();

  @override
  Future<Result<int>> addExpense(Expense draft) async {
    try {
      if (draft.amount <= 0) {
        return const Error(ValidationFailure('المبلغ يجب أن يكون أكبر من صفر'));
      }
      final code = draft.code.isNotEmpty ? draft.code : await _db.expensesDao.nextCode();
      final id = await _db.expensesDao.createExpense(
        code: code,
        categoryId: draft.categoryId,
        amount: draft.amount,
        employeeId: draft.employeeId,
        branchId: draft.branchId,
        notes: draft.notes,
      );

      AuditService.log(
        action: 'تسجيل مصروف جديد #$code',
        module: 'المصروفات',
        userId: draft.employeeId,
        branchId: draft.branchId,
        affectedRecord: 'Expense #$id',
        newValue: 'المبلغ: ${draft.amount} ج.م | البيان: ${draft.notes ?? "-"}',
      );

      return Success(id);
    } catch (e) {
      return Error(BusinessRuleFailure('$e'.replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Result<bool>> updateExpense(Expense expense) async {
    try {
      if (expense.id == null) {
        return const Error(ValidationFailure('معرف المصروف مفقود'));
      }
      if (expense.amount <= 0) {
        return const Error(ValidationFailure('المبلغ يجب أن يكون أكبر من صفر'));
      }
      await _db.expensesDao.updateFields(
        expense.id!,
        db.ExpensesCompanion(
          categoryId: Value(expense.categoryId),
          amount: Value(expense.amount),
          notes: Value(expense.notes),
        ),
      );

      AuditService.log(
        action: 'تعديل بيانات المصروف #${expense.code}',
        module: 'المصروفات',
        userId: expense.employeeId,
        affectedRecord: 'Expense #${expense.id}',
        newValue: 'المبلغ الجديد: ${expense.amount} ج.م | البيان: ${expense.notes ?? "-"}',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل تعديل المصروف: $e'));
    }
  }

  @override
  Future<Result<bool>> archiveExpense(int id) async {
    try {
      await _db.expensesDao.archive(id);

      AuditService.log(
        action: 'حذف / أرشفة مصروف #$id',
        module: 'المصروفات',
        affectedRecord: 'Expense #$id',
        newValue: 'تم الحذف والأرشفة',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل أرشفة المصروف: $e'));
    }
  }

  @override
  Future<List<ExpenseCategoryEntry>> getCategories() async {
    final rows = await _db.expensesDao.categoriesList();
    return rows
        .map((c) => ExpenseCategoryEntry(
              id: c.id,
              name: c.name,
              description: c.description,
            ))
        .toList();
  }

  @override
  Future<int> addCategory(String name, {String? description}) =>
      _db.expensesDao.addCategory(name, description: description);

  @override
  Future<void> archiveCategory(int id) => _db.expensesDao.archiveCategory(id);

  @override
  Future<Result<MonthlyExpenseSummary>> getMonthlySummary(
      DateTime monthStart, int? branchId) async {
    try {
      final row = await _db.expensesDao.monthlySummary(monthStart, branchId);
      return Success(MonthlyExpenseSummary(
        total: row.total,
        byCategory: row.byCategory
            .map((c) => CategoryExpenseBreakdown(
                  categoryName: c.name,
                  amount: c.amount,
                ))
            .toList(),
      ));
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل ملخص المصروفات: $e'));
    }
  }
}
