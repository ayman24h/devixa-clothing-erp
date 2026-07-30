import '../../../../core/utils/result.dart';
import '../entities/expense.dart';

abstract class ExpensesRepository {
  Future<Result<List<ExpenseListEntry>>> getExpenses({
    String? search,
    int? categoryId,
    DateTime? dateFrom,
    DateTime? dateTo,
    int? employeeId,
    int? branchId,
  });
  Future<Result<Expense>> getExpense(int id);
  Future<String> nextCode();
  Future<Result<int>> addExpense(Expense draft);
  Future<Result<bool>> updateExpense(Expense expense);
  Future<Result<bool>> archiveExpense(int id);
  Future<List<ExpenseCategoryEntry>> getCategories();
  Future<int> addCategory(String name, {String? description});
  Future<void> archiveCategory(int id);
  Future<Result<MonthlyExpenseSummary>> getMonthlySummary(
      DateTime monthStart, int? branchId);
}
