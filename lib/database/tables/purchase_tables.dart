import 'package:drift/drift.dart';

import 'auth_tables.dart';
import 'crm_tables.dart';
import 'inventory_tables.dart';

/// Purchase invoices table schema.
class PurchaseInvoices extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceNumber => text()();
  DateTimeColumn get invoiceDate =>
      dateTime().withDefault(currentDateAndTime)();
  IntColumn get supplierId => integer().nullable().references(Suppliers, #id)();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  IntColumn get employeeId => integer().nullable().references(Users, #id)();
  // Payment method: cash | credit
  TextColumn get paymentMethod => text().withDefault(const Constant('cash'))();
  RealColumn get subtotal => real().withDefault(const Constant(0))();
  RealColumn get discount => real().withDefault(const Constant(0))();
  RealColumn get total => real().withDefault(const Constant(0))();
  RealColumn get paid => real().withDefault(const Constant(0))();
  RealColumn get remaining => real().withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
  // Invoice status: active | cancelled
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get createdBy => integer().nullable().references(Users, #id)();
  IntColumn get updatedBy => integer().nullable().references(Users, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [{invoiceNumber}];
}

/// Purchase invoice items table schema.
class PurchaseItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get purchaseId => integer().references(PurchaseInvoices, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  RealColumn get purchasePrice => real().withDefault(const Constant(0))();
  RealColumn get total => real().withDefault(const Constant(0))();
}

