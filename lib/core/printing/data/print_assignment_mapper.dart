// ===========================================================================
// PrintAssignmentMapper — DB PrintAssignment row ⇄ domain PrintAssignment.
// ===========================================================================

import 'package:drift/drift.dart';

import '../../../database/app_database.dart' as db;
import '../model/print_assignment.dart';

class PrintAssignmentMapper {
  const PrintAssignmentMapper();

  PrintAssignment toDomain(db.PrintAssignment row) => PrintAssignment(
        id: row.id,
        documentType: row.documentType,
        printTemplateId: row.printTemplateId,
        printerProfileId: row.printerProfileId,
        branchId: row.branchId,
        userId: row.userId,
        copies: row.copies,
        autoPrint: row.autoPrint,
        isActive: row.isActive,
      );

  db.PrintAssignmentsCompanion toCompanion(
    PrintAssignment a, {
    bool forUpdate = false,
  }) {
    return db.PrintAssignmentsCompanion(
      documentType: Value(a.documentType),
      printTemplateId: Value(a.printTemplateId),
      printerProfileId: Value(a.printerProfileId),
      branchId: Value(a.branchId),
      userId: Value(a.userId),
      copies: Value(a.copies),
      autoPrint: Value(a.autoPrint),
      isActive: Value(a.isActive),
      updatedAt: forUpdate ? Value(DateTime.now()) : const Value.absent(),
    );
  }
}
