// ===========================================================================
// A4Template — A4 page format template (backward compatibility).
//
// Preserves the original A4 layout for customer statements and any future
// documents that genuinely need A4.  Invoice/receipt printing now defaults
// to 80mm, but this template remains available for companies that prefer A4.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../print_data_models.dart';
import '../print_page_formats.dart';
import '../print_template.dart';

class A4Template extends PrintTemplate {
  @override
  String get displayName => 'A4';

  @override
  PdfPageFormat get pageFormat => PrintPageFormats.a4;

  @override
  Future<pw.Document> buildCustomerStatement(
      CustomerStatementPrintData data) async {
    final doc = pw.Document();
    final font = await loadRegularFont();
    final bold = await loadBoldFont();

    doc.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: font, bold: bold),
        build: (context) => [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                data.companyName,
                style: pw.TextStyle(
                    fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text('كشف حساب عميل',
                  style: const pw.TextStyle(fontSize: 14)),
            ],
          ),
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
          pw.Text('الفواتير',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['رقم الفاتورة', 'التاريخ', 'النوع', 'الإجمالي', 'المتبقي'],
            data: data.invoiceRows
                .map((r) => [
                      r.invoiceNumber,
                      r.date,
                      r.type,
                      r.total,
                      r.remaining,
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text('سجل الدفعات',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['الإيصال', 'التاريخ', 'المبلغ', 'الموظف'],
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
        ],
      ),
    );
    return doc;
  }
}
