// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_dao.dart';

// ignore_for_file: type=lint
mixin _$SettingsDaoMixin on DatabaseAccessor<AppDatabase> {
  $AppSettingsTable get appSettings => attachedDatabase.appSettings;
  $PrintTemplatesTable get printTemplates => attachedDatabase.printTemplates;
  $BarcodeTemplatesTable get barcodeTemplates =>
      attachedDatabase.barcodeTemplates;
  $BackupsTable get backups => attachedDatabase.backups;
  SettingsDaoManager get managers => SettingsDaoManager(this);
}

class SettingsDaoManager {
  final _$SettingsDaoMixin _db;
  SettingsDaoManager(this._db);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db.attachedDatabase, _db.appSettings);
  $$PrintTemplatesTableTableManager get printTemplates =>
      $$PrintTemplatesTableTableManager(
        _db.attachedDatabase,
        _db.printTemplates,
      );
  $$BarcodeTemplatesTableTableManager get barcodeTemplates =>
      $$BarcodeTemplatesTableTableManager(
        _db.attachedDatabase,
        _db.barcodeTemplates,
      );
  $$BackupsTableTableManager get backups =>
      $$BackupsTableTableManager(_db.attachedDatabase, _db.backups);
}
