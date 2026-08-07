import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/print_assignment_tables.dart';

part 'print_assignments_dao.g.dart';

/// Data Access Object for print assignments persistence and resolution.
@DriftAccessor(tables: [PrintAssignments])
class PrintAssignmentsDao extends DatabaseAccessor<AppDatabase>
    with _$PrintAssignmentsDaoMixin {
  PrintAssignmentsDao(super.db);

  /// Retrieves all global active assignments (where branch_id and user_id are NULL).
  Future<List<PrintAssignment>> allGlobal() =>
      (select(printAssignments)
            ..where(
              (t) =>
                  t.isActive.equals(true) &
                  t.branchId.isNull() &
                  t.userId.isNull(),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.documentType)]))
          .get();

  /// Retrieves global default assignment for a specific document type.
  Future<PrintAssignment?> forDocumentType(String documentType) =>
      (select(printAssignments)
            ..where(
              (t) =>
                  t.documentType.equals(documentType) &
                  t.branchId.isNull() &
                  t.userId.isNull() &
                  t.isActive.equals(true),
            )
            ..limit(1))
          .getSingleOrNull();

  Future<PrintAssignment?> findById(int id) =>
      (select(printAssignments)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<int> add(PrintAssignmentsCompanion data) =>
      into(printAssignments).insert(data);

  Future<int> updateFields(int id, PrintAssignmentsCompanion data) =>
      (update(printAssignments)..where((t) => t.id.equals(id))).write(data);

  Future<int> remove(int id) =>
      (delete(printAssignments)..where((t) => t.id.equals(id))).go();

  /// Creates or updates global print assignment for a document type (idempotent).
  Future<void> upsertGlobal(
    String documentType,
    PrintAssignmentsCompanion data,
  ) async {
    await transaction(() async {
      final existing = await forDocumentType(documentType);
      if (existing == null) {
        await into(printAssignments).insert(
          data.copyWith(documentType: Value(documentType)),
        );
      } else {
        await (update(printAssignments)
              ..where((t) => t.id.equals(existing.id)))
            .write(data);
      }
    });
  }
}

