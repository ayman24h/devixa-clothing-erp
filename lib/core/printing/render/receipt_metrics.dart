// ===========================================================================
// ReceiptMetrics — deterministic content-height estimation for continuous
// rolls (58/80mm receipts).
//
// ROOT-CAUSE FIX for "prints forever / long blank feed": a continuous-roll
// receipt MUST size its PDF page to the actual content height. We compute that
// height in millimetres from the data using the SAME typography constants used
// to lay it out, so the estimate tracks the layout. The final page height is
// clamped in PaperFormat.toPdfPageFormat, so a bad estimate can never produce
// an infinite or zero-height page.
// ===========================================================================

import 'package:pdf/pdf.dart';

import '../print_data_models.dart';
import 'pdf_widgets.dart';

class ReceiptMetrics {
  ReceiptMetrics._();

  // Extra spacing primitives (mm).
  static const double _gapSmallMm = 1.0;
  static const double _dividerMm = 2.5;
  static const double _sectionGapMm = 2.0;
  static const double _safetyMm = 8.0; // trailing feed so the cut clears text
  static const int _charsPerLineApprox = 24; // wrap heuristic for product name

  /// One text line height in mm for a given point size.
  static double _lineMm(double fontPt) =>
      (fontPt * PdfTypography.leading) / PdfPageFormat.mm;

  /// Inner content height (mm) for a sales/purchase invoice receipt.
  static double invoiceContentMm(InvoicePrintData d) {
    double h = 0;
    h += _lineMm(PdfTypography.company) + _gapSmallMm; // company
    h += _lineMm(PdfTypography.title); // "فاتورة ..."
    h += _dividerMm;
    h += 4 * _lineMm(PdfTypography.kv); // number, date, customer, type
    h += _dividerMm;
    h += _lineMm(PdfTypography.item) + _gapSmallMm; // items header
    for (final it in d.items) {
      final nameLines = it.product.length > _charsPerLineApprox ? 2 : 1;
      h += nameLines * _lineMm(PdfTypography.item);
      if (it.serial != null && it.serial!.isNotEmpty) {
        h += _lineMm(PdfTypography.itemSerial);
      }
      h += _lineMm(PdfTypography.itemMeta) + _gapSmallMm;
    }
    h += _dividerMm;
    h += _lineMm(PdfTypography.kv); // subtotal
    h += _lineMm(PdfTypography.kv); // discount (reserve space)
    h += _lineMm(PdfTypography.total); // total
    h += 2 * _lineMm(PdfTypography.kv); // paid, remaining
    h += _dividerMm;
    if (d.notes != null && d.notes!.isNotEmpty) {
      h += _lineMm(PdfTypography.small) + _dividerMm;
    }
    h += _sectionGapMm;
    h += _lineMm(PdfTypography.footer) + _lineMm(PdfTypography.small);
    return h + _safetyMm;
  }

  /// Inner content height (mm) for an installment collection receipt.
  static double installmentReceiptContentMm(InstallmentReceiptPrintData d) {
    double h = 0;
    h += _lineMm(PdfTypography.company) + _gapSmallMm;
    h += _lineMm(PdfTypography.title);
    h += _dividerMm;
    h += 4 * _lineMm(PdfTypography.kv); // receipt, date, customer, contract
    h += _dividerMm;
    h += _lineMm(PdfTypography.kv); // "المبلغ المحصّل"
    h += _lineMm(16); // amount (large)
    h += _dividerMm;
    h += _sectionGapMm;
    h += _lineMm(PdfTypography.footer) + _lineMm(PdfTypography.small);
    return h + _safetyMm;
  }

  /// Inner content height (mm) for a customer statement on a roll.
  static double statementContentMm(CustomerStatementPrintData d) {
    double h = 0;
    h += _lineMm(PdfTypography.company) + _gapSmallMm;
    h += _lineMm(PdfTypography.title);
    h += _dividerMm;
    h += 3 * _lineMm(PdfTypography.kv); // customer, code, phone
    h += _dividerMm;
    h += 3 * _lineMm(PdfTypography.kv); // purchases, paid, remaining
    h += _dividerMm;
    h += _lineMm(PdfTypography.item); // "الفواتير"
    h += d.invoiceRows.length * 2 * _lineMm(PdfTypography.small);
    h += _dividerMm;
    h += _lineMm(PdfTypography.item); // "سجل الدفعات"
    h += d.paymentRows.length * _lineMm(PdfTypography.small);
    h += _dividerMm;
    h += 2 * _lineMm(PdfTypography.small); // signatures
    return h + _safetyMm;
  }
}
