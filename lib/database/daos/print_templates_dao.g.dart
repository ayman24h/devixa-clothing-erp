// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'print_templates_dao.dart';

// ignore_for_file: type=lint
mixin _$PrintTemplatesDaoMixin on DatabaseAccessor<AppDatabase> {
  $PrintTemplatesTable get printTemplates => attachedDatabase.printTemplates;
  $BarcodeTemplatesTable get barcodeTemplates =>
      attachedDatabase.barcodeTemplates;
  PrintTemplatesDaoManager get managers => PrintTemplatesDaoManager(this);
}

class PrintTemplatesDaoManager {
  final _$PrintTemplatesDaoMixin _db;
  PrintTemplatesDaoManager(this._db);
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
}
