import 'package:drift/drift.dart';

/// Physical printer profile definitions table schema.
///
/// Stores physical printer parameters including system device name, paper dimensions, DPI, printable bounds, margins, and paper capabilities.
class PrinterProfiles extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().withLength(min: 1, max: 120)();

  /// System printer device identifier name as reported by OS print subsystem.
  TextColumn get printerName => text()();

  // ---- Paper format (stored fully so custom sizes persist) ----
  TextColumn get paperFormatId => text().withLength(min: 1, max: 60)();
  RealColumn get paperWidthMm => real()();
  RealColumn get paperHeightMm => real()();
  BoolColumn get continuousRoll =>
      boolean().withDefault(const Constant(false))();

  IntColumn get dpi => integer().withDefault(const Constant(203))();

  // ---- Printer hardware unprintable area (mm) ----
  RealColumn get printableLeftMm => real().withDefault(const Constant(0))();
  RealColumn get printableTopMm => real().withDefault(const Constant(0))();
  RealColumn get printableRightMm => real().withDefault(const Constant(0))();
  RealColumn get printableBottomMm => real().withDefault(const Constant(0))();

  // ---- Additional user margins (mm) ----
  RealColumn get marginLeftMm => real().withDefault(const Constant(0))();
  RealColumn get marginTopMm => real().withDefault(const Constant(0))();
  RealColumn get marginRightMm => real().withDefault(const Constant(0))();
  RealColumn get marginBottomMm => real().withDefault(const Constant(0))();

  // Orientation: portrait | landscape
  TextColumn get orientation =>
      text().withDefault(const Constant('portrait'))();

  IntColumn get copies => integer().withDefault(const Constant(1))();
  BoolColumn get autoCut => boolean().withDefault(const Constant(false))();

  // ---- Capabilities (routing is by capability, never by brand) ----
  BoolColumn get receiptSupported =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get invoiceSupported =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get barcodeSupported =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get statementSupported =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get autoCutSupported =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
}

