// ===========================================================================
// PrintTemplate — abstract base for all printable templates.
//
// Each concrete template knows how to render one (or more) document types
// into a pw.Document using a specific page format (80mm, A4, 50mm label, …).
//
// To add a new template:
//   1. Create a class extending PrintTemplate.
//   2. Implement buildInvoice / buildInstallmentReceipt / etc. as needed.
//   3. Register it in PrintService._templates.
// No changes to existing templates, business logic, or caller code required.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'print_data_models.dart';

abstract class PrintTemplate {
  /// Human-readable name shown in UI / logs.
  String get displayName;

  /// Page format used by this template (e.g. 80mm roll, A4, 50×40mm label).
  PdfPageFormat get pageFormat;

  // ---- Font helpers ---------------------------------------------------------

  /// Load the regular Arabic font (Cairo) from Google Fonts.
  Future<pw.Font> loadRegularFont() async {
    return await PdfGoogleFonts.cairoRegular();
  }

  /// Load the bold Arabic font (Cairo Bold) from Google Fonts.
  Future<pw.Font> loadBoldFont() async {
    return await PdfGoogleFonts.cairoBold();
  }

  // ---- Document builders (override only the ones this template supports) ----

  Future<pw.Document> buildInvoice(InvoicePrintData data) async {
    throw UnsupportedError('$displayName does not support invoices');
  }

  Future<pw.Document> buildInstallmentReceipt(
      InstallmentReceiptPrintData data) async {
    throw UnsupportedError(
        '$displayName does not support installment receipts');
  }

  Future<pw.Document> buildCustomerStatement(
      CustomerStatementPrintData data) async {
    throw UnsupportedError(
        '$displayName does not support customer statements');
  }

  Future<pw.Document> buildBarcodeLabels(List<BarcodeLabelData> labels) async {
    throw UnsupportedError('$displayName does not support barcode labels');
  }
}
