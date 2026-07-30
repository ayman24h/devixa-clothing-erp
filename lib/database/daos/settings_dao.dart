import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/settings_tables.dart';
import '../tables/system_tables.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [AppSettings, PrintTemplates, BarcodeTemplates, Backups])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  // ---- AppSettings (سجل واحد) ----

  Future<AppSetting?> getSettings() =>
      (select(appSettings)..limit(1)).getSingleOrNull();

  Future<int> insertSettings(AppSettingsCompanion data) =>
      into(appSettings).insert(data);

  Future<int> updateSettings(AppSettingsCompanion data) =>
      (update(appSettings)..where((t) => t.id.equals(1))).write(data);

  /// يرجع الإعدادات إن وُجدت، أو null إن لم تُنشأ بعد (قبل الإعداد الأولي).
  /// لا ينشئ سجلًا افتراضيًا — شاشة الإعداد الأولي هي المسؤولة عن إنشائه.
  Future<AppSetting?> getOrCreateSettings() async {
    return getSettings();
  }

  // ---- PrintTemplates ----

  Future<List<PrintTemplate>> allPrintTemplates() =>
      (select(printTemplates)
            ..where((t) => t.isActive.equals(true))
            ..orderBy([(t) => OrderingTerm.desc(t.isDefault)]))
          .get();

  Future<PrintTemplate?> findPrintTemplateById(int id) =>
      (select(printTemplates)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<PrintTemplate?> defaultPrintTemplate(String documentType) =>
      (select(printTemplates)
            ..where(
              (t) =>
                  t.documentType.equals(documentType) &
                  t.isDefault.equals(true) &
                  t.isActive.equals(true),
            )
            ..limit(1))
          .getSingleOrNull();

  Future<int> addPrintTemplate(PrintTemplatesCompanion data) =>
      into(printTemplates).insert(data);

  Future<int> updatePrintTemplate(int id, PrintTemplatesCompanion data) =>
      (update(printTemplates)..where((t) => t.id.equals(id))).write(data);

  Future<int> deletePrintTemplate(int id) =>
      (update(printTemplates)..where((t) => t.id.equals(id))).write(
        const PrintTemplatesCompanion(isActive: Value(false)),
      );

  Future<void> setDefaultPrintTemplate(int id, String documentType) async {
    await (update(printTemplates)..where(
          (t) => t.documentType.equals(documentType) & t.isDefault.equals(true),
        ))
        .write(const PrintTemplatesCompanion(isDefault: Value(false)));
    await (update(printTemplates)..where((t) => t.id.equals(id))).write(
      const PrintTemplatesCompanion(isDefault: Value(true)),
    );
  }

  // ---- BarcodeTemplates ----

  Future<List<BarcodeTemplate>> allBarcodeTemplates() =>
      (select(barcodeTemplates)
            ..where((t) => t.isActive.equals(true))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<List<BarcodeTemplate>> barcodeTemplatesForPrint(int printTemplateId) =>
      (select(barcodeTemplates)
            ..where(
              (t) =>
                  t.printTemplateId.equals(printTemplateId) &
                  t.isActive.equals(true),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<BarcodeTemplate?> findBarcodeTemplateById(int id) => (select(
    barcodeTemplates,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> addBarcodeTemplate(BarcodeTemplatesCompanion data) =>
      into(barcodeTemplates).insert(data);

  Future<int> updateBarcodeTemplate(int id, BarcodeTemplatesCompanion data) =>
      (update(barcodeTemplates)..where((t) => t.id.equals(id))).write(data);

  Future<int> deleteBarcodeTemplate(int id) =>
      (update(barcodeTemplates)..where((t) => t.id.equals(id))).write(
        const BarcodeTemplatesCompanion(isActive: Value(false)),
      );

  // ---- Backups ----

  Future<List<Backup>> allBackups() =>
      (select(backups)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();

  Future<int> addBackup(BackupsCompanion data) => into(backups).insert(data);

  Future<int> deleteBackup(int id) =>
      (delete(backups)..where((t) => t.id.equals(id))).go();

  Future<Backup?> findBackupById(int id) =>
      (select(backups)..where((t) => t.id.equals(id))).getSingleOrNull();
}
