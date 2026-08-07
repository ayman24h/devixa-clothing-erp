import 'package:drift/drift.dart';

import 'auth_tables.dart';
import 'crm_tables.dart';
import 'inventory_tables.dart';

/// Sales invoices table schema.
class Invoices extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceNumber => text()();
  DateTimeColumn get invoiceDate => dateTime().withDefault(currentDateAndTime)();
  IntColumn get customerId => integer().nullable().references(Customers, #id)();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  IntColumn get employeeId => integer().nullable().references(Users, #id)();
  // Payment type: cash | installment
  TextColumn get type => text()();
  RealColumn get subtotal => real().withDefault(const Constant(0))();
  RealColumn get discount => real().withDefault(const Constant(0))();
  RealColumn get paid => real().withDefault(const Constant(0))();
  RealColumn get remaining => real().withDefault(const Constant(0))();
  RealColumn get total => real().withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
  // Invoice status: active | cancelled | returned
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get updatedBy => integer().nullable().references(Users, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [{invoiceNumber}];
}

/// Invoice line items table schema.
class InvoiceItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get invoiceId => integer().references(Invoices, #id)();
  IntColumn get serialId => integer().nullable().references(ProductSerials, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  RealColumn get price => real()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  RealColumn get discount => real().withDefault(const Constant(0))();
  RealColumn get total => real()();
}

/// Sales returns table schema.
class Returns extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get returnNumber => text()();
  IntColumn get invoiceId => integer().references(Invoices, #id)();
  IntColumn get customerId => integer().nullable().references(Customers, #id)();
  DateTimeColumn get returnDate => dateTime().withDefault(currentDateAndTime)();
  TextColumn get reason => text().nullable()();
  IntColumn get employeeId => integer().nullable().references(Users, #id)();
  // Return status: pending | approved | rejected
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get approvedBy => integer().nullable().references(Users, #id)();
  DateTimeColumn get approvedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [{returnNumber}];
}

/// Sales return items table schema.
class ReturnItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get returnId => integer().references(Returns, #id)();
  IntColumn get serialId => integer().nullable().references(ProductSerials, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get reason => text().nullable()();
  TextColumn get condition => text().nullable()();
}

