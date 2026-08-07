import 'package:drift/drift.dart';

import 'auth_tables.dart';

/// Notifications table schema.
class Notifications extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  // Priority: low | normal | high | critical
  TextColumn get priority => text().withDefault(const Constant('normal'))();
  TextColumn get type => text()();
  TextColumn get relatedRecord => text().nullable()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Audit log activity trail table schema.
class AuditLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId => integer().nullable().references(Users, #id)();
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  TextColumn get action => text()();
  TextColumn get module => text()();
  TextColumn get affectedRecord => text().nullable()();
  TextColumn get oldValue => text().nullable()();
  TextColumn get newValue => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// System settings configuration table schema.
class AppSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get companyName =>
      text().nullable()();
  TextColumn get logo => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get currency => text().withDefault(const Constant('EGP'))();
  TextColumn get theme => text().withDefault(const Constant('light'))();
  TextColumn get backupPath => text().nullable()();
  BoolColumn get autoBackup => boolean().withDefault(const Constant(false))();
  TextColumn get language => text().withDefault(const Constant('ar'))();
  TextColumn get commercialRegister => text().nullable()();
}

/// Database backup log table schema.
class Backups extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get path => text()();
  IntColumn get size => integer().withDefault(const Constant(0))();
  IntColumn get createdBy => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get status => text().withDefault(const Constant('completed'))();
}

/// System error logs table schema.
class SystemLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  // Level: info | warning | error
  TextColumn get level => text()();
  TextColumn get error => text().nullable()();
  TextColumn get stackTrace => text().nullable()();
  BoolColumn get resolved => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

