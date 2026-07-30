// ===========================================================================
// CustomerStatementRenderer — customer account statement.
//
// Roll → single content-sized page (condensed). Sheet (A4) → MultiPage with
// proper tables that paginate for long histories and always terminate.
// Content sections are shared where the layout is identical.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../print_data_models.dart';
import 'document_renderer.dart';
import 'pdf_widgets.dart';
import 'receipt_metrics.dart';
import 'render_spec.dart';

class CustomerStatementRenderer
    extends DocumentRenderer<CustomerStatementPrintData> {
  const CustomerStatementRenderer();

  @override
  Future<pw.Document> render(
      CustomerStatementPrintData data, RenderSpec spec) async {
    final doc = pw.Document();
    final pf = spec.paperFormat;

    if (pf.continuousRoll) {
      final contentMm = ReceiptMetrics.statementContentMm(data);
      doc.addPage(
        pw.Page(
          pageFormat: pf.toPdfPageFormat(
              contentHeightMm: contentMm + pf.margins.vertical),
          theme: spec.theme,
          textDirection: pw.TextDirection.rtl,
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: _rollSections(data, spec),
          ),
        ),
      );
    } else {
      doc.addPage(
        pw.MultiPage(
          pageFormat: pf.toPdfPageFormat(),
          theme: spec.theme,
          textDirection: pw.TextDirection.rtl,
          build: (context) => _sheetSections(data, spec),
        ),
      );
    }
    return doc;
  }

  // ---- Roll (condensed) ----------------------------------------------------

  List<pw.Widget> _rollSections(
      CustomerStatementPrintData data, RenderSpec spec) {
    final font = spec.regularFont;
    final bold = spec.boldFont;
    return [
      PdfWidgets.centerText(data.companyName, bold,
          fontSize: PdfTypography.company, bold: true),
      pw.SizedBox(height: 2),
      PdfWidgets.centerText('كشف حساب عميل', font, fontSize: PdfTypography.title),
      PdfWidgets.divider(),
      PdfWidgets.kvRow('العميل', data.customerName, font),
      PdfWidgets.kvRow('الكود', data.customerCode, font),
      PdfWidgets.kvRow('الهاتف', data.phone, font),
      PdfWidgets.divider(),
      PdfWidgets.kvRow('إجمالي المشتريات', data.totalPurchases, font),
      PdfWidgets.kvRow('المسدد', data.totalPaid, font),
      PdfWidgets.kvRow('المتبقي', data.remaining, font,
          bold: true, boldFont: bold, fontSize: PdfTypography.total),
      PdfWidgets.dashedDivider(),
      pw.Text('الفواتير',
          style: pw.TextStyle(font: bold, fontSize: PdfTypography.item)),
      pw.SizedBox(height: 2),
      ...data.invoiceRows.map((row) => _rollInvoiceRow(row, font, bold)),
      PdfWidgets.dashedDivider(),
      pw.Text('سجل الدفعات',
          style: pw.TextStyle(font: bold, fontSize: PdfTypography.item)),
      pw.SizedBox(height: 2),
      ...data.paymentRows.map((row) => _rollPaymentRow(row, font)),
      PdfWidgets.dashedDivider(),
      pw.SizedBox(height: 6),
      PdfWidgets.centerText('توقيع العميل: ____________', font,
          fontSize: PdfTypography.small),
      pw.SizedBox(height: 2),
      PdfWidgets.centerText('توقيع المسؤول: ____________', font,
          fontSize: PdfTypography.small),
    ];
  }

  pw.Widget _rollInvoiceRow(
      StatementInvoiceRow row, pw.Font font, pw.Font bold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(row.invoiceNumber,
                  style: pw.TextStyle(font: bold, fontSize: PdfTypography.small)),
              pw.Text(row.date,
                  style: pw.TextStyle(
                      font: font,
                      fontSize: PdfTypography.itemSerial,
                      color: PdfColors.grey600)),
            ],
          ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('متبقي: ${row.remaining}',
                  style: pw.TextStyle(
                      font: font,
                      fontSize: PdfTypography.itemSerial,
                      color: PdfColors.grey700)),
              pw.Text(row.total,
                  style: pw.TextStyle(font: font, fontSize: PdfTypography.small)),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _rollPaymentRow(StatementPaymentRow row, pw.Font font) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(row.amount,
              style: pw.TextStyle(font: font, fontSize: PdfTypography.small)),
          pw.Text(row.date,
              style: pw.TextStyle(
                  font: font,
                  fontSize: PdfTypography.itemSerial,
                  color: PdfColors.grey600)),
        ],
      ),
    );
  }

  // ---- Sheet (A4 tables) ---------------------------------------------------

  List<pw.Widget> _sheetSections(
      CustomerStatementPrintData data, RenderSpec spec) {
    final font = spec.regularFont;
    final bold = spec.boldFont;
    return [
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(data.companyName,
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.Text('كشف حساب عميل', style: const pw.TextStyle(fontSize: 14)),
        ],
      ),
      pw.SizedBox(height: 8),
      pw.Text('العميل: ${data.customerName} (${data.customerCode})'),
      pw.Text('الهاتف: ${data.phone}'),
      pw.SizedBox(height: 12),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('إجمالي المشتريات: ${data.totalPurchases}'),
          pw.Text('المسدد: ${data.totalPaid}'),
          pw.Text('المتبقي: ${data.remaining}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
      ),
      pw.SizedBox(height: 16),
      pw.Text('الفواتير', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 6),
      pw.TableHelper.fromTextArray(
        headers: const [
          'رقم الفاتورة',
          'التاريخ',
          'النوع',
          'الإجمالي',
          'المتبقي',
        ],
        data: data.invoiceRows
            .map((r) => [r.invoiceNumber, r.date, r.type, r.total, r.remaining])
            .toList(),
      ),
      pw.SizedBox(height: 16),
      pw.Text('سجل الدفعات',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 6),
      pw.TableHelper.fromTextArray(
        headers: const ['الإيصال', 'التاريخ', 'المبلغ', 'الموظف'],
        data: data.paymentRows
            .map((r) => [r.receiptNumber, r.date, r.amount, r.employee])
            .toList(),
      ),
      pw.SizedBox(height: 40),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('توقيع العميل: ____________'),
          pw.Text('توقيع المسؤول: ____________'),
        ],
      ),
    ];
  }
}
