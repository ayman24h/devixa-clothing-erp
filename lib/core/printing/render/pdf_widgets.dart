// ===========================================================================
// PdfTypography + PdfWidgets — shared, paper-agnostic layout primitives.
//
// These builders are reused by every renderer (roll and sheet) so invoice /
// receipt / statement layouts are defined ONCE. No magic numbers: all sizes
// are named constants here.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Named font sizes (points). Replaces scattered magic numbers.
class PdfTypography {
  PdfTypography._();

  static const double company = 14;
  static const double title = 10;
  static const double kv = 9;
  static const double total = 11;
  static const double item = 9;
  static const double itemSerial = 7;
  static const double itemMeta = 8;
  static const double footer = 9;
  static const double small = 8;

  /// Line leading factor used both for layout and height estimation.
  static const double leading = 1.4;
}

class PdfWidgets {
  PdfWidgets._();

  static pw.Widget divider() => pw.Container(
        height: 0.5,
        color: PdfColors.grey400,
        margin: const pw.EdgeInsets.symmetric(vertical: 4),
      );

  static pw.Widget dashedDivider() => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          children: List.generate(
            30,
            (_) => pw.Expanded(
              child: pw.Container(
                height: 0.5,
                color: PdfColors.grey400,
                margin: const pw.EdgeInsets.symmetric(horizontal: 0.5),
              ),
            ),
          ),
        ),
      );

  /// Key-value row: value on the left, label on the right (works under RTL).
  static pw.Widget kvRow(
    String label,
    String value,
    pw.Font font, {
    double fontSize = PdfTypography.kv,
    bool bold = false,
    pw.Font? boldFont,
  }) {
    final style = pw.TextStyle(
      font: bold ? (boldFont ?? font) : font,
      fontSize: fontSize,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(value, style: style),
          pw.Text(label, style: style),
        ],
      ),
    );
  }

  static pw.Widget centerText(
    String text,
    pw.Font font, {
    double fontSize = PdfTypography.kv,
    bool bold = false,
    PdfColor? color,
  }) {
    return pw.Center(
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          font: font,
          fontSize: fontSize,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    );
  }
}
