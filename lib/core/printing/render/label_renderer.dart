// ===========================================================================
// LabelRenderer — barcode labels on exact media.
//
// ROOT-CAUSE FIX for "shifted to one side":
//   • The PDF page size equals the physical label EXACTLY (from PaperFormat).
//   • PDF margin is ZERO — the printer's printable area (carried on the
//     PrinterProfile and already folded into PaperFormat.margins) is the ONLY
//     border authority, so there is no double margin and no arbitrary offset.
//   • Layout is LTR and explicitly centered — a symmetric label needs no RTL,
//     which was flipping cross-axis alignment before.
//
// One label per page; the document terminates after the last label.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../print_data_models.dart';
import 'document_renderer.dart';
import 'render_spec.dart';

class LabelRenderer extends DocumentRenderer<List<BarcodeLabelData>> {
  const LabelRenderer();

  // Fractions of the label height allocated to each region (no magic numbers
  // scattered through the layout).
  static const double _barcodeHeightFraction = 0.45;

  @override
  Future<pw.Document> render(
      List<BarcodeLabelData> labels, RenderSpec spec) async {
    final doc = pw.Document();
    final pf = spec.paperFormat;
    final font = spec.regularFont;
    final bold = spec.boldFont;

    final PdfPageFormat pageFormat = pf.toPdfPageFormat();
    final double barcodeHeightPt =
        pageFormat.availableHeight * _barcodeHeightFraction;

    for (final label in labels) {
      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          theme: spec.theme,
          build: (context) {
            return pw.Center(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    label.productName,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(font: font, fontSize: 7),
                    maxLines: 2,
                    overflow: pw.TextOverflow.clip,
                  ),
                  pw.SizedBox(height: 2),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.code128(),
                    data: label.barcode,
                    width: pageFormat.availableWidth,
                    height: barcodeHeightPt,
                    drawText: false,
                  ),
                  pw.SizedBox(height: 1),
                  pw.Text(
                    label.barcode,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(font: font, fontSize: 6),
                  ),
                  if (label.sellingPrice != null) ...[
                    pw.SizedBox(height: 1),
                    pw.Text(
                      label.sellingPrice!,
                      style: pw.TextStyle(font: bold, fontSize: 8),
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
