// ===========================================================================
// PrintService — central orchestrator for all printing.
//
// Responsibilities:
//   1. Hold a registry of available PrintTemplates.
//   2. Route each document type to the appropriate template.
//   3. Provide a single API surface for the rest of the app.
//
// In a multi-tenant SaaS scenario, each company can have its own preferred
// template per document type.  Currently the defaults are:
//   - invoices / receipts → Receipt80Template (80mm thermal)
//   - barcode labels      → BarcodeLabelTemplate (50×40mm)
//   - customer statements → Receipt80Template (80mm thermal, condensed)
//
// To change which template a company uses, call setTemplate() — no caller
// code changes needed.
// ===========================================================================

import 'package:pdf/widgets.dart' as pw;

import 'print_data_models.dart';
import 'print_template.dart';
import 'templates/barcode_label_template.dart';
import 'templates/receipt80_template.dart';
import 'package:pdf/pdf.dart';

/// Returned by the PrintService when the caller needs both the built
/// `pw.Document` and the intended `PdfPageFormat` (so the OS print dialog
/// can be opened with the correct paper size).
class PrintDocumentWithFormat {
  PrintDocumentWithFormat(this.document, this.format);
  final pw.Document document;
  final PdfPageFormat format;
}

class PrintService {
  PrintService() {
    // Register default templates.
    _receiptTemplate = Receipt80Template();
    _labelTemplate = BarcodeLabelTemplate();
    _statementTemplate = Receipt80Template();
  }

  /// Template used for invoices and receipts (80mm by default).
  late PrintTemplate _receiptTemplate;

  /// Template used for barcode labels (50×40mm by default).
  late PrintTemplate _labelTemplate;

  /// Template used for customer statements (80mm by default).
  late PrintTemplate _statementTemplate;

  /// Override the receipt/invoice template (e.g. switch to 58mm or A4).
  void setReceiptTemplate(PrintTemplate template) {
    _receiptTemplate = template;
  }

  /// Override the barcode label template.
  void setLabelTemplate(PrintTemplate template) {
    _labelTemplate = template;
  }

  /// Override the customer statement template.
  void setStatementTemplate(PrintTemplate template) {
    _statementTemplate = template;
  }

  // ---- Public API -----------------------------------------------------------

  Future<pw.Document> buildInvoice(InvoicePrintData data) =>
      _receiptTemplate.buildInvoice(data);

  Future<PrintDocumentWithFormat> buildInvoiceWithFormat(
    InvoicePrintData data,
  ) async => PrintDocumentWithFormat(
    await buildInvoice(data),
    _receiptTemplate.pageFormat,
  );

  Future<pw.Document> buildInstallmentReceipt(
    InstallmentReceiptPrintData data,
  ) => _receiptTemplate.buildInstallmentReceipt(data);

  Future<PrintDocumentWithFormat> buildInstallmentReceiptWithFormat(
    InstallmentReceiptPrintData data,
  ) async => PrintDocumentWithFormat(
    await buildInstallmentReceipt(data),
    _receiptTemplate.pageFormat,
  );

  Future<pw.Document> buildCustomerStatement(CustomerStatementPrintData data) =>
      _statementTemplate.buildCustomerStatement(data);

  Future<PrintDocumentWithFormat> buildCustomerStatementWithFormat(
    CustomerStatementPrintData data,
  ) async => PrintDocumentWithFormat(
    await buildCustomerStatement(data),
    _statementTemplate.pageFormat,
  );

  Future<pw.Document> buildBarcodeLabels(List<BarcodeLabelData> labels) =>
      _labelTemplate.buildBarcodeLabels(labels);

  Future<PrintDocumentWithFormat> buildBarcodeLabelsWithFormat(
    List<BarcodeLabelData> labels,
  ) async => PrintDocumentWithFormat(
    await buildBarcodeLabels(labels),
    _labelTemplate.pageFormat,
  );
}
