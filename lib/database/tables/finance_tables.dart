import 'package:drift/drift.dart';

import 'auth_tables.dart';

/// Expense categories table schema.
class ExpenseCategories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

/// Operational expenses table schema.
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text()();
  IntColumn get categoryId =>
      integer().nullable().references(ExpenseCategories, #id)();
  RealColumn get amount => real()();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  IntColumn get employeeId => integer().nullable().references(Users, #id)();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  TextColumn get notes => text().nullable()();
  IntColumn get updatedBy => integer().nullable().references(Users, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

/// Cash transactions register table schema.
class CashTransactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  // Transaction type: income | expense | installment | refund
  TextColumn get type => text()();
  RealColumn get openingBalance => real().withDefault(const Constant(0))();
  RealColumn get closingBalance => real().withDefault(const Constant(0))();
  RealColumn get amount => real()();
  TextColumn get reference => text().nullable()();
  IntColumn get employeeId => integer().nullable().references(Users, #id)();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
}

