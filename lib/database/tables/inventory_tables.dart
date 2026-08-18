import 'package:drift/drift.dart';

import 'auth_tables.dart';
import 'crm_tables.dart';

/// Product categories table schema.
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().withLength(min: 1, max: 30)();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get description => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [{code}];
}

/// Product brands table schema.
class Brands extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().withLength(min: 1, max: 30)();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get country => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [{code}];
}

/// Products table schema.
class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().withLength(min: 1, max: 40)();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  IntColumn get brandId => integer().nullable().references(Brands, #id)();
  IntColumn get supplierId => integer().nullable().references(Suppliers, #id)();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  RealColumn get purchasePrice => real().withDefault(const Constant(0))();
  RealColumn get cashPrice => real().withDefault(const Constant(0))();
  RealColumn get installmentPrice => real().withDefault(const Constant(0))();
  IntColumn get warrantyMonths => integer().withDefault(const Constant(0))();
  IntColumn get minStock => integer().withDefault(const Constant(5))();
  TextColumn get description => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [{code}];
}

/// Product serial numbers table schema (primary inventory tracking table).
class ProductSerials extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get serialNumber => text()();
  TextColumn get barcode => text()();
  TextColumn get qrCode => text().nullable()();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  DateTimeColumn get purchaseDate => dateTime().nullable()();
  DateTimeColumn get saleDate => dateTime().nullable()();
  DateTimeColumn get warrantyExpiration => dateTime().nullable()();
  // Status: available | reserved | sold | returned | damaged | lost
  TextColumn get status => text().withDefault(const Constant('available'))();
  IntColumn get invoiceId => integer().nullable()();
  IntColumn get customerId => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {serialNumber},
        {barcode},
      ];
}

/// Stock movement transaction history table schema.
class StockMovements extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get movementDate =>
      dateTime().withDefault(currentDateAndTime)();
  IntColumn get serialId => integer().nullable().references(ProductSerials, #id)();
  IntColumn get productId => integer().nullable().references(Products, #id)();
  // Type: purchase | sale | returned | transfer | adjustment | damage | loss
  TextColumn get type => text()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  IntColumn get userId => integer().nullable()();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  TextColumn get reason => text().nullable()();
  TextColumn get reference => text().nullable()();
}

/// Physical inventory count sessions table schema.
class InventoryCounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sessionName => text()();
  DateTimeColumn get startDate => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get endDate => dateTime().nullable()();
  IntColumn get productId => integer().nullable().references(Products, #id)();
  IntColumn get expectedQuantity => integer().withDefault(const Constant(0))();
  IntColumn get actualQuantity => integer().withDefault(const Constant(0))();
  IntColumn get difference => integer().withDefault(const Constant(0))();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
}

/// Stocktake sessions header table schema.
class Stocktakes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().withLength(min: 1, max: 40)();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  // Status: draft | completed | cancelled
  TextColumn get status => text().withDefault(const Constant('draft'))();
  IntColumn get totalExpectedQty => integer().withDefault(const Constant(0))();
  IntColumn get totalActualQty => integer().withDefault(const Constant(0))();
  IntColumn get totalDifferenceQty => integer().withDefault(const Constant(0))();
  RealColumn get totalDifferenceValue => real().withDefault(const Constant(0))();
  IntColumn get createdById => integer().nullable().references(Users, #id)();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Stocktake detailed items table schema.
class StocktakeItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get stocktakeId => integer().references(Stocktakes, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get expectedQty => integer().withDefault(const Constant(0))();
  IntColumn get actualQty => integer().withDefault(const Constant(0))();
  IntColumn get differenceQty => integer().withDefault(const Constant(0))();
  RealColumn get costPrice => real().withDefault(const Constant(0))();
  RealColumn get differenceValue => real().withDefault(const Constant(0))();
}

