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
  // Transaction type: income | expense | installment | refund | transfer
  TextColumn get type => text()();
  RealColumn get openingBalance => real().withDefault(const Constant(0))();
  RealColumn get closingBalance => real().withDefault(const Constant(0))();
  RealColumn get amount => real()();
  IntColumn get vaultId => integer().nullable()();
  TextColumn get reference => text().nullable()();
  IntColumn get employeeId => integer().nullable().references(Users, #id)();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
}

/// Safes, Cash Drawers, and Bank Accounts table schema.
class Vaults extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  // Type: cash_drawer | main_safe | bank | e_wallet
  TextColumn get type => text().withDefault(const Constant('cash_drawer'))();
  TextColumn get accountNumber => text().nullable()();
  RealColumn get balance => real().withDefault(const Constant(0))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  TextColumn get status => text().withDefault(const Constant('active'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

/// Cashier Shifts table schema (Z-Report & Shift Closing).
class Shifts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get shiftNumber => text()();
  IntColumn get userId => integer().nullable().references(Users, #id)();
  IntColumn get vaultId => integer().nullable().references(Vaults, #id)();
  DateTimeColumn get startTime => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get endTime => dateTime().nullable()();
  RealColumn get startingCash => real().withDefault(const Constant(0))();
  RealColumn get totalSalesCash => real().withDefault(const Constant(0))();
  RealColumn get totalExpensesCash => real().withDefault(const Constant(0))();
  RealColumn get expectedCash => real().withDefault(const Constant(0))();
  RealColumn get actualCash => real().nullable()();
  RealColumn get difference => real().nullable()();
  // Status: open | closed
  TextColumn get status => text().withDefault(const Constant('open'))();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Cash transfers between vaults table schema.
class VaultTransfers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get fromVaultId => integer().references(Vaults, #id)();
  IntColumn get toVaultId => integer().references(Vaults, #id)();
  RealColumn get amount => real()();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  IntColumn get userId => integer().nullable().references(Users, #id)();
  TextColumn get notes => text().nullable()();
  // Status: completed | cancelled
  TextColumn get status => text().withDefault(const Constant('completed'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

