import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// PDF document generation builder supporting Arabic RTL layout formatting.
class PdfService {
  /// Builds a basic sales invoice PDF document.
  Future<pw.Document> buildInvoice({
    required String invoiceNumber,
    required String customerName,
    required List<List<String>> rows,
    required String total,
  }) async {
    final doc = pw.Document();
    final arabicFont = await PdfGoogleFonts.cairoRegular();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: arabicFont),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'فاتورة رقم: $invoiceNumber',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text('العميل: $customerName'),
              pw.SizedBox(height: 16),
              pw.TableHelper.fromTextArray(
                headers: ['الصنف', 'السيريال', 'السعر', 'الكمية', 'الإجمالي'],
                data: rows,
              ),
              pw.SizedBox(height: 16),
              pw.Text(
                'الإجمالي: $total',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ],
          );
        },
      ),
    );
    return doc;
  }

  /// Builds a customer account statement PDF document (A4, RTL).
  Future<pw.Document> buildCustomerStatement({
    required String companyName,
    required String customerName,
    required String customerCode,
    required String phone,
    required String totalPurchases,
    required String totalPaid,
    required String remaining,
    required List<List<String>> invoiceRows,
    required List<List<String>> paymentRows,
  }) async {
    final doc = pw.Document();
    final font = await PdfGoogleFonts.cairoRegular();
    final bold = await PdfGoogleFonts.cairoBold();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: font, bold: bold),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  companyName,
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'كشف حساب عميل',
                  style: const pw.TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
          pw.Text('العميل: $customerName ($customerCode)'),
          pw.Text('الهاتف: $phone'),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('إجمالي المشتريات: $totalPurchases'),
              pw.Text('المسدّد: $totalPaid'),
              pw.Text(
                'المتبقي: $remaining',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'الفواتير',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: [
              'رقم الفاتورة',
              'التاريخ',
              'النوع',
              'الإجمالي',
              'المتبقي',
            ],
            data: invoiceRows,
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'سجل الدفعات',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['الإيصال', 'التاريخ', 'المبلغ', 'الموظف'],
            data: paymentRows,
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

  /// Builds a grid sheet of Code128 barcode labels for serial numbers.
  Future<pw.Document> buildBarcodeLabels(
    List<({String serial, String product})> items,
  ) async {
    final doc = pw.Document();
    final font = await PdfGoogleFonts.cairoRegular();

    const cols = 4;
    const labelWidth = 140.0;
    const labelHeight = 80.0;
    const spacing = 12.0;

    // Partition items into grid rows containing up to `cols` elements
    final rows = <List<pw.Widget>>[];
    var currentRow = <pw.Widget>[];

    for (final it in items) {
      currentRow.add(
        pw.Container(
          width: labelWidth,
          height: labelHeight,
          padding: const pw.EdgeInsets.all(6),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(width: 0.5, color: PdfColors.grey),
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Text(
                it.product,
                style: pw.TextStyle(font: font, fontSize: 8),
                maxLines: 1,
                overflow: pw.TextOverflow.clip,
              ),
              pw.SizedBox(height: 4),
              pw.BarcodeWidget(
                barcode: pw.Barcode.code128(),
                data: it.serial,
                width: 120,
                height: 35,
                drawText: false,
                textStyle: pw.TextStyle(
                  font: font,
                  fontSize: 7,
                  height: 1.8,
                ),
              ),
            ],
          ),
        ),
      );

      if (currentRow.length >= cols) {
        rows.add(currentRow);
        currentRow = [];
      }
    }

    // Pad incomplete final row with empty placeholders
    if (currentRow.isNotEmpty) {
      while (currentRow.length < cols) {
        currentRow.add(pw.SizedBox(width: labelWidth, height: labelHeight));
      }
      rows.add(currentRow);
    }

    // Append rows into A4 pages (8 rows per page)
    const rowsPerPage = 8;
    for (var i = 0; i < rows.length; i += rowsPerPage) {
      final pageRows = rows.sublist(
        i,
        i + rowsPerPage > rows.length ? rows.length : i + rowsPerPage,
      );

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          textDirection: pw.TextDirection.rtl,
          theme: pw.ThemeData.withFont(base: font),
          margin: const pw.EdgeInsets.all(15),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: pageRows.map((rowItems) {
                return pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: spacing),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: rowItems,
                  ),
                );
              }).toList(),
            );
          },
        ),
      );
    }

    return doc;
  }

  /// Builds a sales invoice PDF document (A4, RTL).
  Future<pw.Document> buildSalesInvoice({
    required String companyName,
    required String invoiceNumber,
    required String date,
    required String customer,
    required String type,
    required List<List<String>> items,
    required String subtotal,
    required String discount,
    required String total,
    required String paid,
    required String remaining,
  }) async {
    final doc = pw.Document();
    final font = await PdfGoogleFonts.cairoRegular();
    final bold = await PdfGoogleFonts.cairoBold();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: font, bold: bold),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              companyName,
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('فاتورة: $invoiceNumber'),
                pw.Text('التاريخ: $date'),
              ],
            ),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [pw.Text('العميل: $customer'), pw.Text('النوع: $type')],
            ),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: ['الصنف', 'السيريال', 'السعر', 'الإجمالي'],
              data: items,
            ),
            pw.SizedBox(height: 12),
            pw.Align(
              alignment: pw.Alignment.centerLeft,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('المجموع: $subtotal'),
                  pw.Text('الخصم: $discount'),
                  pw.Text(
                    'الإجمالي: $total',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text('المدفوع: $paid'),
                  pw.Text('المتبقي: $remaining'),
                ],
              ),
            ),
            pw.SizedBox(height: 30),
            pw.Text('شكراً لتعاملكم معنا'),
          ],
        ),
      ),
    );
    return doc;
  }

  /// Builds an installment payment collection receipt PDF document (A5, RTL).
  Future<pw.Document> buildInstallmentReceipt({
    required String companyName,
    required String receiptNumber,
    required String date,
    required String customer,
    required String contract,
    required String amount,
  }) async {
    final doc = pw.Document();
    final font = await PdfGoogleFonts.cairoRegular();
    final bold = await PdfGoogleFonts.cairoBold();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: font, bold: bold),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              companyName,
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text('إيصال تحصيل قسط'),
            pw.Divider(),
            pw.Text('رقم الإيصال: $receiptNumber'),
            pw.Text('التاريخ: $date'),
            pw.Text('العميل: $customer'),
            pw.Text('العقد: $contract'),
            pw.SizedBox(height: 12),
            pw.Text(
              'المبلغ المحصّل: $amount',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 30),
            pw.Text('توقيع المستلم: ____________'),
          ],
        ),
      ),
    );
    return doc;
  }
}

