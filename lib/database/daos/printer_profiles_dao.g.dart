// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'printer_profiles_dao.dart';

// ignore_for_file: type=lint
mixin _$PrinterProfilesDaoMixin on DatabaseAccessor<AppDatabase> {
  $PrinterProfilesTable get printerProfiles => attachedDatabase.printerProfiles;
  PrinterProfilesDaoManager get managers => PrinterProfilesDaoManager(this);
}

class PrinterProfilesDaoManager {
  final _$PrinterProfilesDaoMixin _db;
  PrinterProfilesDaoManager(this._db);
  $$PrinterProfilesTableTableManager get printerProfiles =>
      $$PrinterProfilesTableTableManager(
        _db.attachedDatabase,
        _db.printerProfiles,
      );
}
