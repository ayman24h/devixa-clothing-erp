// ===========================================================================
// Dynamic LabelRenderer — Barcode Labels on Exact Media.
//
// Features:
//   • Auto-scales product title, barcode graphic (Code128), serial number, price.
//   • Centered alignment with zero clipping and proper RTL Arabic shaping.
//   • Guaranteed company name display (from label, AppSettings, or default Devixa).
//   • Enforces bold fonts, clean spacing, and string sanitization.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../print_data_models.dart';
import 'document_renderer.dart';
import 'pdf_widgets.dart';
import 'render_spec.dart';

class LabelRenderer extends DocumentRenderer<List<BarcodeLabelData>> {
  const LabelRenderer();

  static const double _barcodeHeightFraction = 0.40;

  @override
  Future<pw.Document> render(List<BarcodeLabelData> labels, RenderSpec spec) async {
    final doc = pw.Document();
    final pf = spec.paperFormat;
    final bold = spec.boldFont;
    final theme = spec.printTheme;

    final PdfPageFormat pageFormat = pf.toPdfPageFormat();
    final double barcodeHeightPt = (pageFormat.availableHeight * _barcodeHeightFraction).clamp(15.0, 50.0);

    final companySettingsName = spec.appSettings?.companyName?.trim() ?? '';
    final defaultCompany = companySettingsName.isNotEmpty ? companySettingsName : 'Devixa';

    for (final label in labels) {
      final displayCompany = (label.companyName != null && label.companyName!.trim().isNotEmpty)
          ? label.companyName!.trim()
          : defaultCompany;

      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          theme: spec.theme,
          textDirection: pw.TextDirection.rtl,
          build: (context) {
            return pw.Center(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    ERPPrintComponents.clean(displayCompany),
                    textAlign: pw.TextAlign.center,
                    textDirection: pw.TextDirection.rtl,
                    style: ERPPrintComponents.boldText(
                      bold,
                      fontSize: 6.5,
                      color: theme.textMutedColor,
                      extraBold: true,
                    ),
                    maxLines: 1,
                  ),
                  pw.SizedBox(height: 1),
                  pw.Text(
                    ERPPrintComponents.clean(label.productName),
                    textAlign: pw.TextAlign.center,
                    textDirection: pw.TextDirection.rtl,
                    style: ERPPrintComponents.boldText(
                      bold,
                      fontSize: 7.5,
                      color: theme.textColor,
                      extraBold: true,
                    ),
                    maxLines: 2,
                  ),
                  pw.SizedBox(height: 2),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.code128(),
                    data: label.barcode,
                    width: pageFormat.availableWidth * 0.9,
                    height: barcodeHeightPt,
                    drawText: false,
                  ),
                  pw.SizedBox(height: 1),
                  pw.Text(
                    ERPPrintComponents.clean(label.barcode),
                    textAlign: pw.TextAlign.center,
                    style: ERPPrintComponents.boldText(
                      bold,
                      fontSize: 6.5,
                      color: PdfColors.black,
                    ),
                  ),
                  if (label.serialNumber != null && label.serialNumber!.isNotEmpty) ...[
                    pw.SizedBox(height: 0.5),
                    pw.Text(
                      ERPPrintComponents.clean('S/N: ${label.serialNumber}'),
                      style: ERPPrintComponents.boldText(
                        bold,
                        fontSize: 6.0,
                        color: theme.textMutedColor,
                      ),
                    ),
                  ],
                  if (label.sellingPrice != null && label.sellingPrice!.isNotEmpty) ...[
                    pw.SizedBox(height: 1),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
                      decoration: pw.BoxDecoration(
                        color: theme.headerFillColor,
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
                      ),
                      child: pw.Text(
                        ERPPrintComponents.clean(label.sellingPrice!),
                        textDirection: pw.TextDirection.rtl,
                        style: ERPPrintComponents.boldText(
                          bold,
                          fontSize: 8.5,
                          color: theme.headerTextColor == PdfColors.white ? PdfColors.white : theme.primaryColor,
                          extraBold: true,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      );
    }
    return doc;
  }
}
