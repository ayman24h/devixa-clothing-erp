import 'package:drift/drift.dart';

import '../../../database/app_database.dart' as db;
import '../model/edge_insets_mm.dart';
import '../model/paper_format.dart';
import '../model/paper_formats_catalog.dart';
import '../model/print_orientation.dart';
import '../model/printer_capabilities.dart';
import '../model/printer_profile.dart';

class PrinterProfileMapper {
  const PrinterProfileMapper();

  PrinterProfile toDomain(db.PrinterProfile row) {
    final PaperFormat paper = PaperFormat(
      id: row.paperFormatId,
      name:
          PaperFormatsCatalog.byId(row.paperFormatId)?.name ??
          row.paperFormatId,
      widthMm: row.paperWidthMm,
      heightMm: row.paperHeightMm,
      continuousRoll: row.continuousRoll,
      orientation: PrintOrientation.fromValue(row.orientation),
    );

    return PrinterProfile(
      id: row.id,
      name: row.name,
      printerName: row.printerName,
      paperFormat: paper,
      dpi: row.dpi,
      printableArea: EdgeInsetsMm(
        left: row.printableLeftMm,
        top: row.printableTopMm,
        right: row.printableRightMm,
        bottom: row.printableBottomMm,
      ),
      margins: EdgeInsetsMm(
        left: row.marginLeftMm,
        top: row.marginTopMm,
        right: row.marginRightMm,
        bottom: row.marginBottomMm,
      ),
      orientation: PrintOrientation.fromValue(row.orientation),
      copies: row.copies,
      autoCut: row.autoCut,
      capabilities: PrinterCapabilities(
        receiptSupported: row.receiptSupported,
        invoiceSupported: row.invoiceSupported,
        barcodeSupported: row.barcodeSupported,
        statementSupported: row.statementSupported,
        autoCutSupported: row.autoCutSupported,
      ),
      isDefault: row.isDefault,
    );
  }

  db.PrinterProfilesCompanion toCompanion(
    PrinterProfile p, {
    bool forUpdate = false,
  }) {
    return db.PrinterProfilesCompanion(
      name: Value(p.name),
      printerName: Value(p.printerName),
      paperFormatId: Value(p.paperFormat.id),
      paperWidthMm: Value(p.paperFormat.widthMm),
      paperHeightMm: Value(p.paperFormat.heightMm),
      continuousRoll: Value(p.paperFormat.continuousRoll),
      dpi: Value(p.dpi),
      printableLeftMm: Value(p.printableArea.left),
      printableTopMm: Value(p.printableArea.top),
      printableRightMm: Value(p.printableArea.right),
      printableBottomMm: Value(p.printableArea.bottom),
      marginLeftMm: Value(p.margins.left),
      marginTopMm: Value(p.margins.top),
      marginRightMm: Value(p.margins.right),
      marginBottomMm: Value(p.margins.bottom),
      orientation: Value(p.orientation.value),
      copies: Value(p.copies),
      autoCut: Value(p.autoCut),
      receiptSupported: Value(p.capabilities.receiptSupported),
      invoiceSupported: Value(p.capabilities.invoiceSupported),
      barcodeSupported: Value(p.capabilities.barcodeSupported),
      statementSupported: Value(p.capabilities.statementSupported),
      autoCutSupported: Value(p.capabilities.autoCutSupported),
      isDefault: Value(p.isDefault),
      updatedAt: forUpdate ? Value(DateTime.now()) : const Value.absent(),
    );
  }
}
