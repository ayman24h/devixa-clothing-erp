import 'package:equatable/equatable.dart';

/// كيان المصروف.
class Expense extends Equatable {
  const Expense({
    this.id,
    this.code = '',
    this.categoryId,
    required this.amount,
    this.date,
    this.employeeId,
    this.branchId,
    this.notes,
  });

  final int? id;
  final String code;
  final int? categoryId;
  final double amount;
  final DateTime? date;
  final int? employeeId;
  final int? branchId;
  final String? notes;

  @override
  List<Object?> get props => [id, code, amount];
}

/// عنصر قائمة المصروفات.
class ExpenseListEntry extends Equatable {
  const ExpenseListEntry({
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

  @override
  List<Object?> get props => [id, code, amount];
}

/// تصنيف مصروفات.
class ExpenseCategoryEntry extends Equatable {
  const ExpenseCategoryEntry({
    required this.id,
    required this.name,
    this.description,
  });

  final int id;
  final String name;
  final String? description;

  @override
  List<Object?> get props => [id, name];
}

/// ملخص شهري للمصروفات.
class MonthlyExpenseSummary extends Equatable {
  const MonthlyExpenseSummary({
    required this.total,
    required this.byCategory,
  });

  final double total;
  final List<CategoryExpenseBreakdown> byCategory;

  @override
  List<Object?> get props => [total, byCategory];
}

/// تفصيل المصروفات حسب التصنيف.
class CategoryExpenseBreakdown extends Equatable {
  const CategoryExpenseBreakdown({
    required this.categoryName,
    required this.amount,
  });

  final String categoryName;
  final double amount;

  @override
  List<Object?> get props => [categoryName, amount];
}
