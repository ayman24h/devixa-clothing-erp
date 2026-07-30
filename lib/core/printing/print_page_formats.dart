// ===========================================================================
// PrintPageFormats — centralized page format definitions.
//
// All page sizes used by templates are defined here so that no template
// hardcodes raw mm/point values.  Adding a new format (58mm, shipping label,
// etc.) is a one-liner here.
// ===========================================================================

import 'package:pdf/pdf.dart';

class PrintPageFormats {
  PrintPageFormats._();

  /// 80mm thermal receipt roll.
  /// Width 80mm, height = roll (dynamic → use a tall page and let content
  /// flow; the printing library auto-cuts based on content height).
  static final PdfPageFormat receipt80 = PdfPageFormat(
    80 * PdfPageFormat.mm,
    200 * PdfPageFormat.mm, // tall roll; content determines actual height
    marginAll: 3 * PdfPageFormat.mm,
  );

  /// 58mm thermal receipt roll (future use).
  static final PdfPageFormat receipt58 = PdfPageFormat(
    58 * PdfPageFormat.mm,
    200 * PdfPageFormat.mm,
    marginAll: 2 * PdfPageFormat.mm,
  );

  /// Barcode label: 50mm × 40mm.
  static final PdfPageFormat barcodeLabel50x40 = PdfPageFormat(
    50 * PdfPageFormat.mm,
    40 * PdfPageFormat.mm,
    marginAll: 1.5 * PdfPageFormat.mm,
  );

  /// Standard A4 (kept for backward compatibility / future A4 template).
  static const PdfPageFormat a4 = PdfPageFormat.a4;

  /// Standard A5 (kept for backward compatibility).
  static const PdfPageFormat a5 = PdfPageFormat.a5;
}
