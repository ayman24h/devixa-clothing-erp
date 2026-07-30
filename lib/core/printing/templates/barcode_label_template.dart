// ===========================================================================
// BarcodeLabelTemplate — 50mm × 40mm barcode label.
//
// Each label contains:
//   - Product Name (top, centered, small font)
//   - Barcode image (centered, occupies most of the label)
//   - Barcode number (below barcode, centered, small font)
//   - Selling Price (bottom, centered, bold — only if available)
//
// One label per page.  Multiple labels → multiple pages.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../print_data_models.dart';
import '../print_page_formats.dart';
import '../print_template.dart';

class BarcodeLabelTemplate extends PrintTemplate {
  @override
  String get displayName => 'ملصق باركود 50×40mm';

  @override
  PdfPageFormat get pageFormat => PrintPageFormats.barcodeLabel50x40;

  @override
  Future<pw.Document> buildBarcodeLabels(List<BarcodeLabelData> labels) async {
    final doc = pw.Document();
    final font = await loadRegularFont();
    final bold = await loadBoldFont();

    for (final label in labels) {
      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          textDirection: pw.TextDirection.rtl,
          theme: pw.ThemeData.withFont(base: font, bold: bold),
          margin: const pw.EdgeInsets.all(1.5 * PdfPageFormat.mm),
          build: (context) {
            // Available width inside margins (~47mm → ~133pt)
            final availableWidth = pageFormat.availableWidth;
            final barcodeHeight = 22.0; // pt — barcode occupies most of label

            return pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                // Product name
                pw.Text(
                  label.productName,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: font, fontSize: 7),
                  maxLines: 2,
                  overflow: pw.TextOverflow.clip,
                ),
                pw.SizedBox(height: 2),

                // Barcode image — occupies most of the label
                pw.Center(
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.code128(),
                    data: label.barcode,
                    width: availableWidth,
                    height: barcodeHeight,
                    drawText: false,
                  ),
                ),
                pw.SizedBox(height: 1),

                // Barcode number
                pw.Text(
                  label.barcode,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: font, fontSize: 6),
                ),

                // Selling price (if available)
                if (label.sellingPrice != null) ...[
                  pw.SizedBox(height: 1),
                  pw.Text(
                    label.sellingPrice!,
                    style: pw.TextStyle(font: bold, fontSize: 8),
                  ),
                ],
              ],
            );
          },
        ),
      );
    }

    return doc;
  }
}
