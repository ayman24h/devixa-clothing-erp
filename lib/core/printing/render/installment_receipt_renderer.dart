// ===========================================================================
// InstallmentReceiptRenderer — installment collection receipt.
//
// Roll paper → single content-sized page. Sheet paper → single fixed page
// (a receipt is small; MultiPage is unnecessary but still terminates).
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../print_data_models.dart';
import 'document_renderer.dart';
import 'pdf_widgets.dart';
import 'receipt_metrics.dart';
import 'render_spec.dart';

class InstallmentReceiptRenderer
    extends DocumentRenderer<InstallmentReceiptPrintData> {
  const InstallmentReceiptRenderer();

  @override
  Future<pw.Document> render(
      InstallmentReceiptPrintData data, RenderSpec spec) async {
    final doc = pw.Document();
    final pf = spec.paperFormat;

    final PdfPageFormat pageFormat;
    if (pf.continuousRoll) {
      final contentMm = ReceiptMetrics.installmentReceiptContentMm(data);
      pageFormat =
          pf.toPdfPageFormat(contentHeightMm: contentMm + pf.margins.vertical);
    } else {
      pageFormat = pf.toPdfPageFormat();
    }

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        theme: spec.theme,
        textDirection: pw.TextDirection.rtl,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: _sections(data, spec),
        ),
      ),
    );
    return doc;
  }

  List<pw.Widget> _sections(
      InstallmentReceiptPrintData data, RenderSpec spec) {
    final font = spec.regularFont;
    final bold = spec.boldFont;
    return [
      PdfWidgets.centerText(data.companyName, bold,
          fontSize: PdfTypography.company, bold: true),
      pw.SizedBox(height: 2),
      PdfWidgets.centerText('إيصال تحصيل قسط', font,
          fontSize: PdfTypography.title),
      PdfWidgets.divider(),
      PdfWidgets.kvRow('رقم الإيصال', data.receiptNumber, font),
      PdfWidgets.kvRow('التاريخ', data.date, font),
      PdfWidgets.kvRow('العميل', data.customer, font),
      PdfWidgets.kvRow('العقد', data.contract, font),
      PdfWidgets.dashedDivider(),
      pw.SizedBox(height: 4),
      PdfWidgets.centerText('المبلغ المحصّل', font,
          fontSize: PdfTypography.kv),
      PdfWidgets.centerText(data.amount, bold, fontSize: 16, bold: true),
      PdfWidgets.dashedDivider(),
      pw.SizedBox(height: 8),
      PdfWidgets.centerText('توقيع المستلم: ____________', font,
          fontSize: PdfTypography.kv),
      pw.SizedBox(height: 6),
      PdfWidgets.centerText(data.companyName, font,
          fontSize: PdfTypography.small, color: PdfColors.grey600),
    ];
  }
}
