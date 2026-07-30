// ===========================================================================
// Receipt80Template — professional 80mm thermal receipt layout.
//
// Renders invoices, installment receipts, and customer statements on an
// 80mm roll with RTL Arabic support, minimal margins, and POS-style spacing.
//
// All business fields from the original A4 layouts are preserved — only the
// visual layout changes.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../print_data_models.dart';
import '../print_page_formats.dart';
import '../print_template.dart';

class Receipt80Template extends PrintTemplate {
  @override
  String get displayName => 'إيصال حراري 80mm';

  @override
  PdfPageFormat get pageFormat => PrintPageFormats.receipt80;

  // ---- Shared helpers -------------------------------------------------------

  pw.Widget _divider() => pw.Container(
        height: 0.5,
        color: PdfColors.grey400,
        margin: const pw.EdgeInsets.symmetric(vertical: 4),
      );

  pw.Widget _dashedDivider() => pw.Padding(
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

  /// A key-value row where the label is on the right (RTL) and value on left.
  pw.Widget _kvRow(String label, String value, pw.Font font,
      {double fontSize = 9, bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              font: font,
              fontSize: fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            label,
            style: pw.TextStyle(
              font: font,
              fontSize: fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  /// Centered text helper.
  pw.Widget _centerText(String text, pw.Font font,
      {double fontSize = 9, bool bold = false, PdfColor? color}) {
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

  pw.ThemeData _theme(pw.Font font, pw.Font bold) =>
      pw.ThemeData.withFont(base: font, bold: bold);

  // ---- Invoice (sales / purchase / generic) ---------------------------------

  @override
  Future<pw.Document> buildInvoice(InvoicePrintData data) async {
    final doc = pw.Document();
    final font = await loadRegularFont();
    final bold = await loadBoldFont();

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        textDirection: pw.TextDirection.rtl,
        theme: _theme(font, bold),
        margin: const pw.EdgeInsets.symmetric(
          horizontal: 3 * PdfPageFormat.mm,
          vertical: 4 * PdfPageFormat.mm,
        ),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header: company name
              _centerText(data.companyName, bold, fontSize: 14, bold: true),
              pw.SizedBox(height: 2),
              _centerText('فاتورة ${_typeLabel(data.type)}', font,
                  fontSize: 10),
              _divider(),

              // Invoice meta
              _kvRow('رقم الفاتورة', data.invoiceNumber, font),
              _kvRow('التاريخ', data.date, font),
              _kvRow('العميل', data.customer, font),
              _kvRow('النوع', _typeLabel(data.type), font),
              _divider(),

              // Items header
              pw.Text(
                'الأصناف',
                style: pw.TextStyle(font: bold, fontSize: 9),
              ),
              pw.SizedBox(height: 2),

              // Items list — each item as a block
              ...data.items.map((item) => _itemBlock(item, font, bold)),

              _dashedDivider(),

              // Totals
              _kvRow('المجموع', data.subtotal, font),
              if (data.discount.isNotEmpty &&
                  data.discount != '0.00 ج.م' &&
                  data.discount != '0 ج.م')
                _kvRow('الخصم', data.discount, font),
              _kvRow('الإجمالي', data.total, bold, bold: true, fontSize: 11),
              _kvRow('المدفوع', data.paid, font),
              _kvRow('المتبقي', data.remaining, bold, bold: true),

              _dashedDivider(),

              // Notes (if any)
              if (data.notes != null && data.notes!.isNotEmpty) ...[
                _centerText(data.notes!, font,
                    fontSize: 8, color: PdfColors.grey700),
                _dashedDivider(),
              ],

              // Footer
              pw.SizedBox(height: 6),
              _centerText('شكراً لتعاملكم معنا', font, fontSize: 9),
              pw.SizedBox(height: 2),
              _centerText(data.companyName, font,
                  fontSize: 8, color: PdfColors.grey600),
            ],
          );
        },
      ),
    );
    return doc;
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'cash':
        return 'كاش';
      case 'installment':
        return 'تقسيط';
      case 'purchase':
        return 'شراء';
      default:
        return type;
    }
  }

  pw.Widget _itemBlock(PrintLineItem item, pw.Font font, pw.Font bold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(
            item.product,
            style: pw.TextStyle(font: font, fontSize: 9),
            maxLines: 2,
            overflow: pw.TextOverflow.clip,
          ),
          if (item.serial != null && item.serial!.isNotEmpty)
            pw.Text(
              'س: ${item.serial}',
              style: pw.TextStyle(
                  font: font, fontSize: 7, color: PdfColors.grey600),
            ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                item.total,
                style: pw.TextStyle(font: bold, fontSize: 9),
              ),
              pw.Text(
                '${item.price} × ${item.quantity}',
                style: pw.TextStyle(
                    font: font, fontSize: 8, color: PdfColors.grey700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Installment receipt --------------------------------------------------

  @override
  Future<pw.Document> buildInstallmentReceipt(
      InstallmentReceiptPrintData data) async {
    final doc = pw.Document();
    final font = await loadRegularFont();
    final bold = await loadBoldFont();

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        textDirection: pw.TextDirection.rtl,
        theme: _theme(font, bold),
        margin: const pw.EdgeInsets.symmetric(
          horizontal: 3 * PdfPageFormat.mm,
          vertical: 4 * PdfPageFormat.mm,
        ),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _centerText(data.companyName, bold, fontSize: 14, bold: true),
              pw.SizedBox(height: 2),
              _centerText('إيصال تحصيل قسط', font, fontSize: 10),
              _divider(),

              _kvRow('رقم الإيصال', data.receiptNumber, font),
              _kvRow('التاريخ', data.date, font),
              _kvRow('العميل', data.customer, font),
              _kvRow('العقد', data.contract, font),
              _dashedDivider(),

              pw.SizedBox(height: 4),
              _centerText('المبلغ المحصّل', font, fontSize: 9),
              _centerText(data.amount, bold, fontSize: 16, bold: true),
              _dashedDivider(),

              pw.SizedBox(height: 8),
              _centerText('توقيع المستلم: ____________', font, fontSize: 9),
              pw.SizedBox(height: 6),
              _centerText(data.companyName, font,
                  fontSize: 8, color: PdfColors.grey600),
            ],
          );
        },
      ),
    );
    return doc;
  }

  // ---- Customer statement (80mm condensed) ----------------------------------

  @override
  Future<pw.Document> buildCustomerStatement(
      CustomerStatementPrintData data) async {
    final doc = pw.Document();
    final font = await loadRegularFont();
    final bold = await loadBoldFont();

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        textDirection: pw.TextDirection.rtl,
        theme: _theme(font, bold),
        margin: const pw.EdgeInsets.symmetric(
          horizontal: 3 * PdfPageFormat.mm,
          vertical: 4 * PdfPageFormat.mm,
        ),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _centerText(data.companyName, bold, fontSize: 14, bold: true),
              pw.SizedBox(height: 2),
              _centerText('كشف حساب عميل', font, fontSize: 10),
              _divider(),

              _kvRow('العميل', data.customerName, font),
              _kvRow('الكود', data.customerCode, font),
              _kvRow('الهاتف', data.phone, font),
              _divider(),

              // Summary
              _kvRow('إجمالي المشتريات', data.totalPurchases, font),
              _kvRow('المسدد', data.totalPaid, font),
              _kvRow('المتبقي', data.remaining, bold, bold: true, fontSize: 11),
              _dashedDivider(),

              // Invoices
              pw.Text('الفواتير',
                  style: pw.TextStyle(font: bold, fontSize: 9)),
              pw.SizedBox(height: 2),
              ...data.invoiceRows.map(
                (row) => _statementInvoiceRow(row, font, bold),
              ),

              _dashedDivider(),

              // Payments
              pw.Text('سجل الدفعات',
                  style: pw.TextStyle(font: bold, fontSize: 9)),
              pw.SizedBox(height: 2),
              ...data.paymentRows.map(
                (row) => _statementPaymentRow(row, font),
              ),

              _dashedDivider(),
              pw.SizedBox(height: 6),
              _centerText('توقيع العميل: ____________', font, fontSize: 8),
              pw.SizedBox(height: 2),
              _centerText('توقيع المسؤول: ____________', font, fontSize: 8),
            ],
          );
        },
      ),
    );
    return doc;
  }

  pw.Widget _statementInvoiceRow(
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
                  style: pw.TextStyle(font: bold, fontSize: 8)),
              pw.Text(row.date,
                  style: pw.TextStyle(
                      font: font, fontSize: 7, color: PdfColors.grey600)),
            ],
          ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('متبقي: ${row.remaining}',
                  style: pw.TextStyle(
                      font: font, fontSize: 7, color: PdfColors.grey700)),
              pw.Text(row.total,
                  style: pw.TextStyle(font: font, fontSize: 8)),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _statementPaymentRow(StatementPaymentRow row, pw.Font font) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(row.amount, style: pw.TextStyle(font: font, fontSize: 8)),
          pw.Text(row.date,
              style: pw.TextStyle(
                  font: font, fontSize: 7, color: PdfColors.grey600)),
        ],
      ),
    );
  }
}
