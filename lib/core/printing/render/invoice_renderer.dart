// ===========================================================================
// InvoiceRenderer — renders an InvoicePrintData onto ANY paper format.
//
// The invoice *content* is defined once in `_sections`. Geometry is chosen by
// the paper:
//   • continuous roll (58/80mm)  → single pw.Page sized to measured content
//     height (fixes the runaway / blank-feed bug).
//   • sheet (A4)                 → pw.MultiPage that paginates and terminates
//     cleanly (never infinite).
//
// No printer knowledge, no duplicated layout across formats.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../print_data_models.dart';
import 'document_renderer.dart';
import 'pdf_widgets.dart';
import 'receipt_metrics.dart';
import 'render_spec.dart';

class InvoiceRenderer extends DocumentRenderer<InvoicePrintData> {
  const InvoiceRenderer();

  @override
  Future<pw.Document> render(InvoicePrintData data, RenderSpec spec) async {
    final doc = pw.Document();
    final pf = spec.paperFormat;

    if (pf.continuousRoll) {
      final contentMm = ReceiptMetrics.invoiceContentMm(data);
      final pageHeightMm = contentMm + pf.margins.vertical;
      doc.addPage(
        pw.Page(
          pageFormat: pf.toPdfPageFormat(contentHeightMm: pageHeightMm),
          theme: spec.theme,
          textDirection: pw.TextDirection.rtl,
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: _sections(data, spec),
          ),
        ),
      );
    } else {
      doc.addPage(
        pw.MultiPage(
          pageFormat: pf.toPdfPageFormat(),
          theme: spec.theme,
          textDirection: pw.TextDirection.rtl,
          build: (context) => _sections(data, spec),
        ),
      );
    }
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

  List<pw.Widget> _sections(InvoicePrintData data, RenderSpec spec) {
    final font = spec.regularFont;
    final bold = spec.boldFont;
    return [
      PdfWidgets.centerText(data.companyName, bold,
          fontSize: PdfTypography.company, bold: true),
      pw.SizedBox(height: 2),
      PdfWidgets.centerText('فاتورة ${_typeLabel(data.type)}', font,
          fontSize: PdfTypography.title),
      PdfWidgets.divider(),
      PdfWidgets.kvRow('رقم الفاتورة', data.invoiceNumber, font),
      PdfWidgets.kvRow('التاريخ', data.date, font),
      PdfWidgets.kvRow('العميل', data.customer, font),
      PdfWidgets.kvRow('النوع', _typeLabel(data.type), font),
      PdfWidgets.divider(),
      pw.Text('الأصناف',
          style: pw.TextStyle(font: bold, fontSize: PdfTypography.item)),
      pw.SizedBox(height: 2),
      ...data.items.map((item) => _itemBlock(item, font, bold)),
      PdfWidgets.dashedDivider(),
      PdfWidgets.kvRow('المجموع', data.subtotal, font),
      if (data.discount.isNotEmpty &&
          data.discount != '0.00 ج.م' &&
          data.discount != '0 ج.م')
        PdfWidgets.kvRow('الخصم', data.discount, font),
      PdfWidgets.kvRow('الإجمالي', data.total, font,
          bold: true, boldFont: bold, fontSize: PdfTypography.total),
      PdfWidgets.kvRow('المدفوع', data.paid, font),
      PdfWidgets.kvRow('المتبقي', data.remaining, font,
          bold: true, boldFont: bold),
      PdfWidgets.dashedDivider(),
      if (data.notes != null && data.notes!.isNotEmpty) ...[
        PdfWidgets.centerText(data.notes!, font,
            fontSize: PdfTypography.small, color: PdfColors.grey700),
        PdfWidgets.dashedDivider(),
      ],
      pw.SizedBox(height: 6),
      PdfWidgets.centerText('شكراً لتعاملكم معنا', font,
          fontSize: PdfTypography.footer),
      pw.SizedBox(height: 2),
      PdfWidgets.centerText(data.companyName, font,
          fontSize: PdfTypography.small, color: PdfColors.grey600),
    ];
  }

  pw.Widget _itemBlock(PrintLineItem item, pw.Font font, pw.Font bold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(
            item.product,
            style: pw.TextStyle(font: font, fontSize: PdfTypography.item),
            maxLines: 2,
            overflow: pw.TextOverflow.clip,
          ),
          if (item.serial != null && item.serial!.isNotEmpty)
            pw.Text(
              'س: ${item.serial}',
              style: pw.TextStyle(
                  font: font,
                  fontSize: PdfTypography.itemSerial,
                  color: PdfColors.grey600),
            ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(item.total,
                  style: pw.TextStyle(font: bold, fontSize: PdfTypography.item)),
              pw.Text(
                '${item.price} × ${item.quantity}',
                style: pw.TextStyle(
                    font: font,
                    fontSize: PdfTypography.itemMeta,
                    color: PdfColors.grey700),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
