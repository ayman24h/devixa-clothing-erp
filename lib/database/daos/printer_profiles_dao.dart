import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/printer_tables.dart';

part 'printer_profiles_dao.g.dart';

/// Data Access Object for managing printer profile definitions.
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

  /// Returns the first printer profile supporting a specified hardware capability function.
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

  /// Sets a printer profile as default while resetting default flag on other profiles.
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

