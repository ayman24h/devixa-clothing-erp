import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/printer_tables.dart';

part 'printer_profiles_dao.g.dart';

/// DAO لإدارة ملفات تعريف الطابعات (CRUD + الافتراضي).
///
/// لا يحتوي على أي منطق عرض أو تحويل إلى نماذج الـ domain — التحويل يتم في طبقة
/// الـ mapper/repository. مسؤولية هذا الـ DAO هي الوصول للبيانات فقط.
@DriftAccessor(tables: [PrinterProfiles])
class PrinterProfilesDao extends DatabaseAccessor<AppDatabase>
    with _$PrinterProfilesDaoMixin {
  PrinterProfilesDao(super.db);

  Future<List<PrinterProfile>> all() =>
      (select(printerProfiles)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<PrinterProfile?> findById(int id) =>
      (select(printerProfiles)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<PrinterProfile?> defaultProfile() =>
      (select(printerProfiles)
            ..where((t) => t.isDefault.equals(true))
            ..limit(1))
          .getSingleOrNull();

  /// أول ملف تعريف يدعم قدرة معينة (يُستخدم عند غياب اختيار صريح).
  Future<PrinterProfile?> firstSupporting(
    GeneratedColumn<bool> Function(PrinterProfiles t) capability,
  ) {
    return (select(printerProfiles)
          ..where((t) => capability(t).equals(true))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> add(PrinterProfilesCompanion data) =>
      into(printerProfiles).insert(data);

  Future<int> updateFields(int id, PrinterProfilesCompanion data) =>
      (update(printerProfiles)..where((t) => t.id.equals(id))).write(data);

  Future<int> remove(int id) =>
      (delete(printerProfiles)..where((t) => t.id.equals(id))).go();

  /// تعيين ملف تعريف كافتراضي مع إلغاء الافتراضي عن البقية (داخل معاملة).
  Future<void> setDefault(int id) async {
    await transaction(() async {
      await (update(printerProfiles)
            ..where((t) => t.isDefault.equals(true)))
          .write(const PrinterProfilesCompanion(isDefault: Value(false)));
      await (update(printerProfiles)..where((t) => t.id.equals(id)))
          .write(const PrinterProfilesCompanion(isDefault: Value(true)));
    });
  }
}
