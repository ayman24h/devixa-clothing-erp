import 'package:drift/drift.dart';

import '../../core/enums/enums.dart';
import '../app_database.dart';
import '../tables/finance_tables.dart';

part 'expenses_dao.g.dart';

// ---- Row Projection Classes ----

/// DTO representing an expense entry row for list display.
class ExpenseListRow {
  ExpenseListRow({
    required this.id,
    required this.code,
    required this.categoryName,
    required this.amount,
    required this.date,
    required this.employeeName,
    required this.notes,
    required this.status,
  });
  final int id;
  final String code;
  final String? categoryName;
  final double amount;
  final DateTime date;
  final String employeeName;
  final String? notes;
  final String status;
}

/// DTO representing an expense category entry.
class ExpenseCategoryRow {
  ExpenseCategoryRow(this.id, this.name, this.description);
  final int id;
  final String name;
  final String? description;
}

/// DTO representing monthly expense statistics grouped by category.
class MonthlySummaryRow {
  MonthlySummaryRow({
    required this.total,
    required this.byCategory,
  });
  final double total;
  final List<({String name, double amount})> byCategory;
}

/// Data Access Object for expense management and cash transaction logging.
@DriftAccessor(tables: [Expenses, ExpenseCategories])
class ExpensesDao extends DatabaseAccessor<AppDatabase>
    with _$ExpensesDaoMixin {
  ExpensesDao(super.db);

  int _sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

  // ---- Expenses CRUD ----

  Future<Expense?> findById(int id) =>
      (select(expenses)..where((e) => e.id.equals(id))).getSingleOrNull();

  /// Generates the next sequential expense code (e.g. `EXP-000001`).
  Future<String> nextCode() async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id),0)+1 AS n FROM expenses")
        .getSingle();
    return 'EXP-${row.read<int>('n').toString().padLeft(6, '0')}';
  }

  Future<int> add(ExpensesCompanion expense) =>
      into(expenses).insert(expense);

  Future<int> updateFields(int id, ExpensesCompanion data) =>
      (update(expenses)..where((e) => e.id.equals(id))).write(data);

  Future<void> archive(int id) {
    return (update(expenses)..where((e) => e.id.equals(id))).write(
      ExpensesCompanion(
        deletedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<ExpenseListRow>> list({
    String? search,
    int? categoryId,
    DateTime? dateFrom,
    DateTime? dateTo,
    int? employeeId,
    int? branchId,
  }) async {
    final where = <String>['e.deleted_at IS NULL'];
    final vars = <Variable>[];
    if (categoryId != null) {
      where.add('e.category_id = ?');
      vars.add(Variable.withInt(categoryId));
    }
    if (employeeId != null) {
      where.add('e.employee_id = ?');
      vars.add(Variable.withInt(employeeId));
    }
    if (branchId != null) {
      where.add('e.branch_id = ?');
      vars.add(Variable.withInt(branchId));
    }
    if (dateFrom != null) {
      where.add('e.date >= ?');
      vars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      where.add('e.date < ?');
      vars.add(Variable.withInt(_sec(dateTo)));
    }
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add('(e.code LIKE ? OR e.notes LIKE ? OR cat.name LIKE ? OR u.full_name LIKE ?)');
      vars.addAll([
        Variable.withString(like),
        Variable.withString(like),
        Variable.withString(like),
        Variable.withString(like),
      ]);
    }
    final rows = await customSelect(
      "SELECT e.id, e.code, e.amount, e.date, e.notes, "
      "COALESCE(cat.name,'-') AS cat_name, "
      "COALESCE(u.full_name,'') AS emp, "
      "CASE WHEN e.deleted_at IS NULL THEN 'active' ELSE 'archived' END AS status "
      "FROM expenses e "
      "LEFT JOIN expense_categories cat ON cat.id=e.category_id "
      "LEFT JOIN users u ON u.id=e.employee_id "
      "WHERE ${where.join(' AND ')} ORDER BY e.id DESC LIMIT 300",
      variables: vars,
    ).get();
    return rows
        .map((r) => ExpenseListRow(
              id: r.read<int>('id'),
              code: r.read<String>('code'),
              categoryName: r.read<String>('cat_name'),
              amount: r.read<double>('amount'),
              date: r.read<DateTime>('date'),
              employeeName: r.read<String>('emp'),
              notes: r.read<String?>('notes'),
              status: r.read<String>('status'),
            ))
        .toList();
  }

  // ---- Categories ----

  Future<List<ExpenseCategoryRow>> categoriesList() async {
    final rows = await (select(expenseCategories)
          ..where((c) => c.deletedAt.isNull())
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
    return rows.map((c) => ExpenseCategoryRow(c.id, c.name, c.description)).toList();
  }

  Future<int> addCategory(String name, {String? description}) {
    return into(expenseCategories).insert(
      ExpenseCategoriesCompanion.insert(
        name: name,
        description: Value(description),
      ),
    );
  }

  Future<void> archiveCategory(int id) =>
      (update(expenseCategories)..where((c) => c.id.equals(id)))
          .write(ExpenseCategoriesCompanion(deletedAt: Value(DateTime.now())));

  // ---- Monthly summary ----

  Future<MonthlySummaryRow> monthlySummary(
      DateTime monthStart, int? branchId) async {
    final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 1);
    final branchClause = branchId == null ? '' : ' AND branch_id = $branchId';
    final totalRow = await customSelect(
      "SELECT COALESCE(SUM(amount),0) AS v FROM expenses "
      "WHERE date >= ? AND date < ? AND deleted_at IS NULL$branchClause",
      variables: [
        Variable.withInt(_sec(monthStart)),
        Variable.withInt(_sec(monthEnd)),
      ],
    ).getSingle();
    final catRows = await customSelect(
      "SELECT COALESCE(cat.name,'Uncategorized') AS name, "
      "COALESCE(SUM(e.amount),0) AS amount "
      "FROM expenses e LEFT JOIN expense_categories cat ON cat.id=e.category_id "
      "WHERE e.date >= ? AND e.date < ? AND e.deleted_at IS NULL$branchClause "
      "GROUP BY cat.name ORDER BY amount DESC",
      variables: [
        Variable.withInt(_sec(monthStart)),
        Variable.withInt(_sec(monthEnd)),
      ],
    ).get();
    return MonthlySummaryRow(
      total: totalRow.read<double>('v'),
      byCategory: catRows
          .map((r) => (name: r.read<String>('name'), amount: r.read<double>('amount')))
          .toList(),
    );
  }

  // ---- Create expense with cash transaction ----

  /// Creates a new operational expense and logs a corresponding cash outflow transaction within a single atomic database transaction.
  Future<int> createExpense({
    required String code,
    int? categoryId,
    required double amount,
    int? employeeId,
    int? branchId,
    String? notes,
  }) async {
    if (amount <= 0) throw Exception('Amount must be greater than zero');
    return transaction(() async {
      final id = await into(expenses).insert(
        ExpensesCompanion.insert(
          code: code,
          categoryId: Value(categoryId),
          amount: amount,
          employeeId: Value(employeeId),
          branchId: Value(branchId),
          notes: Value(notes),
        ),
      );
      // Record cash transaction
      await into(db.cashTransactions).insert(
        CashTransactionsCompanion.insert(
          type: CashTransactionType.expense.value,
          amount: amount,
          reference: Value(code),
          employeeId: Value(employeeId),
          branchId: Value(branchId),
        ),
      );
      return id;
    });
  }
}

