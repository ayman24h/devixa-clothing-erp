import 'package:drift/drift.dart';

import 'auth_tables.dart';
import 'crm_tables.dart';
import 'sales_tables.dart';

/// Installment contracts table schema.
class InstallmentContracts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get contractNumber => text()();
  IntColumn get invoiceId => integer().references(Invoices, #id)();
  IntColumn get customerId => integer().references(Customers, #id)();
  RealColumn get downPayment => real().withDefault(const Constant(0))();
  RealColumn get remainingAmount => real().withDefault(const Constant(0))();
  IntColumn get installmentCount => integer()();
  RealColumn get monthlyAmount => real()();
  DateTimeColumn get firstDueDate => dateTime()();
  DateTimeColumn get lastDueDate => dateTime()();
  // Contract status: active | completed | defaulted | cancelled
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {contractNumber},
        {invoiceId}, // One installment contract per invoice
      ];
}

/// Installment payment schedule items table schema.
class Installments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(InstallmentContracts, #id)();
  IntColumn get installmentNumber => integer()();
  DateTimeColumn get dueDate => dateTime()();
  RealColumn get amount => real()();
  RealColumn get paidAmount => real().withDefault(const Constant(0))();
  DateTimeColumn get paymentDate => dateTime().nullable()();
  // Installment status: pending | paid | late | cancelled
  TextColumn get status => text().withDefault(const Constant('pending'))();
}

/// Installment collection payment receipts table schema.
class InstallmentPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get installmentId => integer().references(Installments, #id)();
  DateTimeColumn get paymentDate => dateTime().withDefault(currentDateAndTime)();
  RealColumn get amount => real()();
  IntColumn get employeeId => integer().nullable().references(Users, #id)();
  TextColumn get receiptNumber => text().nullable()();
  TextColumn get notes => text().nullable()();
}

