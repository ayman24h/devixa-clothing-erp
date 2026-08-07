import 'package:drift/drift.dart';

import 'auth_tables.dart';

/// Customers table schema.
class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().withLength(min: 1, max: 30)();
  TextColumn get fullName => text().withLength(min: 1, max: 150)();
  TextColumn get phone => text()();
  TextColumn get altPhone => text().nullable()();
  TextColumn get nationalId => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get city => text().nullable()();
  TextColumn get governorate => text().nullable()();
  TextColumn get occupation => text().nullable()();
  TextColumn get employer => text().nullable()();
  RealColumn get monthlyIncome => real().nullable()();
  TextColumn get guarantorName => text().nullable()();
  TextColumn get guarantorPhone => text().nullable()();
  DateTimeColumn get birthDate => dateTime().nullable()();
  TextColumn get gender => text().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get registrationDate =>
      dateTime().withDefault(currentDateAndTime)();
  // Status options: active | inactive | archived | blacklisted | completed
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get branchId =>
      integer().nullable().references(Branches, #id)();
  IntColumn get createdBy => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {code},
      ];
}

/// Suppliers table schema.
class Suppliers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().withLength(min: 1, max: 30)();
  TextColumn get name => text().withLength(min: 1, max: 150)();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get branchId =>
      integer().nullable().references(Branches, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {code},
      ];
}

