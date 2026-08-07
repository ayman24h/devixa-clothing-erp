import 'package:drift/drift.dart';

import 'auth_tables.dart'; // Branches, Users
import 'printer_tables.dart'; // PrinterProfiles
import 'settings_tables.dart'; // PrintTemplates

/// Print assignment table mapping document types to print templates and physical printers.
///
/// Relationship: DocumentType -> PrintTemplate + PrinterProfile
///
/// Supported Document Types:
///   sales_invoice | installment_receipt | customer_statement | barcode_label
class PrintAssignments extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Document type identifier string (snake_case format).
  TextColumn get documentType => text().withLength(min: 1, max: 40)();

  /// Associated print template ID (NULL defaults to document type default template).
  IntColumn get printTemplateId =>
      integer().nullable().references(PrintTemplates, #id)();

  /// Associated physical printer profile ID (NULL defaults to printer capability resolver).
  IntColumn get printerProfileId =>
      integer().nullable().references(PrinterProfiles, #id)();

  // Future scoping columns (NULL = global default assignment)
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  IntColumn get userId => integer().nullable().references(Users, #id)();

  /// Number of copies per print job (>= 1).
  IntColumn get copies => integer().withDefault(const Constant(1))();

  /// Direct silent printing flag bypassing print preview dialog.
  BoolColumn get autoPrint => boolean().withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
}

