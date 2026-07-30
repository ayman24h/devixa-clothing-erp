// ===========================================================================
// PrinterProfile — a configurable, database-backed description of a physical
// printer as the system should drive it. NO printer-brand knowledge.
//
// The rest of the app selects a profile (e.g. "Invoice Printer",
// "Barcode Printer") and the printing pipeline uses ONLY the data here:
// which OS printer, which paper format, DPI, printable area, margins,
// orientation, copies, auto-cut, and capabilities.
// ===========================================================================

import 'edge_insets_mm.dart';
import 'paper_format.dart';
import 'print_orientation.dart';
import 'printer_capabilities.dart';

class PrinterProfile {
  const PrinterProfile({
    this.id,
    required this.name,
    required this.printerName,
    required this.paperFormat,
    this.dpi = 203,
    this.printableArea = EdgeInsetsMm.zero,
    this.margins = EdgeInsetsMm.zero,
    this.orientation = PrintOrientation.portrait,
    this.copies = 1,
    this.autoCut = false,
    this.capabilities = const PrinterCapabilities(),
    this.isDefault = false,
  });

  /// Database primary key (null before first insert).
  final int? id;

  /// User-facing profile name, e.g. "Front Desk 80mm".
  final String name;

  /// The exact OS printer name/url used by the platform print API.
  final String printerName;

  /// The paper this profile prints on.
  final PaperFormat paperFormat;

  /// Printer resolution. 203 dpi is typical for thermal; 300/600 for laser.
  final int dpi;

  /// The printer's unprintable border (the hardware margin). This is what
  /// causes "shifted to one side" when ignored — here it is explicit data.
  final EdgeInsetsMm printableArea;

  /// Additional user margins applied on top of the printable area.
  final EdgeInsetsMm margins;

  final PrintOrientation orientation;

  /// Number of copies (>= 1).
  final int copies;

  /// Whether to trigger the cutter after each job (only if capability allows).
  final bool autoCut;

  final PrinterCapabilities capabilities;

  final bool isDefault;

  /// The paper format this profile prints on, with the profile's orientation
  /// and effective margins (printable area + user margins) applied. This is the
  /// geometry handed to the renderer / PDF layer.
  PaperFormat get effectivePaperFormat {
    final EdgeInsetsMm combined = EdgeInsetsMm(
      left: printableArea.left + margins.left,
      top: printableArea.top + margins.top,
      right: printableArea.right + margins.right,
      bottom: printableArea.bottom + margins.bottom,
    );
    return paperFormat.copyWith(
      margins: combined,
      orientation: orientation,
    );
  }

  PrinterProfile copyWith({
    int? id,
    String? name,
    String? printerName,
    PaperFormat? paperFormat,
    int? dpi,
    EdgeInsetsMm? printableArea,
    EdgeInsetsMm? margins,
    PrintOrientation? orientation,
    int? copies,
    bool? autoCut,
    PrinterCapabilities? capabilities,
    bool? isDefault,
  }) {
    return PrinterProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      printerName: printerName ?? this.printerName,
      paperFormat: paperFormat ?? this.paperFormat,
      dpi: dpi ?? this.dpi,
      printableArea: printableArea ?? this.printableArea,
      margins: margins ?? this.margins,
      orientation: orientation ?? this.orientation,
      copies: copies ?? this.copies,
      autoCut: autoCut ?? this.autoCut,
      capabilities: capabilities ?? this.capabilities,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PrinterProfile &&
      other.id == id &&
      other.name == name &&
      other.printerName == printerName &&
      other.paperFormat == paperFormat &&
      other.dpi == dpi &&
      other.printableArea == printableArea &&
      other.margins == margins &&
      other.orientation == orientation &&
      other.copies == copies &&
      other.autoCut == autoCut &&
      other.capabilities == capabilities &&
      other.isDefault == isDefault;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        printerName,
        paperFormat,
        dpi,
        printableArea,
        margins,
        orientation,
        copies,
        autoCut,
        capabilities,
        isDefault,
      );

  @override
  String toString() =>
      'PrinterProfile($id, $name → $printerName, ${paperFormat.id}, ${dpi}dpi)';
}
