import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/settings_tables.dart';

part 'print_templates_dao.g.dart';

/// DAO خاص بنظام الطباعة للوصول إلى قوالب الطباعة والباركود.
///
/// منفصل عن SettingsDao عمدًا حتى يمتلك نظام الطباعة مسار وصوله الخاص
/// (Clean Architecture / فصل الاهتمامات). يُشارك نفس الجداول دون تعارض.
@DriftAccessor(tables: [PrintTemplates, BarcodeTemplates])
class PrintTemplatesDao extends DatabaseAccessor<AppDatabase>
    with _$PrintTemplatesDaoMixin {
  PrintTemplatesDao(super.db);

  Future<List<PrintTemplate>> all() =>
      (select(printTemplates)
            ..where((t) => t.isActive.equals(true))
            ..orderBy([(t) => OrderingTerm.desc(t.isDefault)]))
          .get();

  Future<PrintTemplate?> findById(int id) =>
      (select(printTemplates)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  /// القالب الافتراضي لنوع مستند.
  Future<PrintTemplate?> defaultFor(String documentType) =>
      (select(printTemplates)
            ..where(
              (t) =>
                  t.documentType.equals(documentType) &
                  t.isDefault.equals(true) &
                  t.isActive.equals(true),
            )
            ..limit(1))
          .getSingleOrNull();

  /// أول قالب نشط لنوع مستند (يُستخدم عند غياب قالب افتراضي).
  Future<PrintTemplate?> firstFor(String documentType) =>
      (select(printTemplates)
            ..where(
              (t) =>
                  t.documentType.equals(documentType) &
                  t.isActive.equals(true),
            )
            ..limit(1))
          .getSingleOrNull();

  /// إعداد الباركود المرتبط بقالب (إن وُجد).
  Future<BarcodeTemplate?> barcodeFor(int printTemplateId) =>
      (select(barcodeTemplates)
            ..where(
              (t) =>
                  t.printTemplateId.equals(printTemplateId) &
                  t.isActive.equals(true),
            )
            ..limit(1))
          .getSingleOrNull();
}
