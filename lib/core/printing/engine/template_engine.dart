// ===========================================================================
// TemplateEngine — owns the renderer instances and exposes typed build
// methods. It maps a document type to its renderer without the caller knowing
// which renderer is used, and without any printer knowledge.
// ===========================================================================

import 'package:pdf/widgets.dart' as pw;

import '../print_data_models.dart';
import '../render/customer_statement_renderer.dart';
import '../render/document_renderer.dart';
import '../render/installment_receipt_renderer.dart';
import '../render/invoice_renderer.dart';
import '../render/label_renderer.dart';
import '../render/render_spec.dart';

class TemplateEngine {
  const TemplateEngine({
    DocumentRenderer<InvoicePrintData> invoice = const InvoiceRenderer(),
    DocumentRenderer<InstallmentReceiptPrintData> installmentReceipt =
        const InstallmentReceiptRenderer(),
    DocumentRenderer<CustomerStatementPrintData> statement =
        const CustomerStatementRenderer(),
    DocumentRenderer<List<BarcodeLabelData>> labels = const LabelRenderer(),
  })  : _invoice = invoice,
        _installmentReceipt = installmentReceipt,
        _statement = statement,
        _labels = labels;

  final DocumentRenderer<InvoicePrintData> _invoice;
  final DocumentRenderer<InstallmentReceiptPrintData> _installmentReceipt;
  final DocumentRenderer<CustomerStatementPrintData> _statement;
  final DocumentRenderer<List<BarcodeLabelData>> _labels;

  Future<pw.Document> invoice(InvoicePrintData data, RenderSpec spec) =>
      _invoice.render(data, spec);

  Future<pw.Document> installmentReceipt(
          InstallmentReceiptPrintData data, RenderSpec spec) =>
      _installmentReceipt.render(data, spec);

  Future<pw.Document> statement(
          CustomerStatementPrintData data, RenderSpec spec) =>
      _statement.render(data, spec);

  Future<pw.Document> labels(List<BarcodeLabelData> data, RenderSpec spec) =>
      _labels.render(data, spec);
}
