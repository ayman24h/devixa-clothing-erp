import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/settings_tables.dart';

part 'print_templates_dao.g.dart';

/// Data Access Object for managing print templates and barcode layout configurations.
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

  /// Returns the default print template for a specific document type.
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

  /// Returns the first active print template for a document type.
  Future<PrintTemplate?> firstFor(String documentType) =>
      (select(printTemplates)
            ..where(
              (t) =>
                  t.documentType.equals(documentType) &
                  t.isActive.equals(true),
            )
            ..limit(1))
          .getSingleOrNull();

  /// Returns the associated barcode label configuration template for a print template.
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

