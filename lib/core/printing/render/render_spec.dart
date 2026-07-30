// ===========================================================================
// RenderSpec — everything a renderer needs to lay out a document, decoupled
// from printers and from font loading.
//
// It carries the resolved PaperFormat (geometry) plus the pre-loaded fonts.
// The same document data rendered with different RenderSpecs (80mm vs A4)
// produces correct output without any renderer duplication.
// ===========================================================================

import 'package:pdf/widgets.dart' as pw;

import '../model/paper_format.dart';
import 'pdf_font_provider.dart';

class RenderSpec {
  const RenderSpec({
    required this.paperFormat,
    required this.regularFont,
    required this.boldFont,
  });

  final PaperFormat paperFormat;
  final pw.Font regularFont;
  final pw.Font boldFont;

  pw.ThemeData get theme =>
      pw.ThemeData.withFont(base: regularFont, bold: boldFont);

  /// Build a RenderSpec for [paperFormat], loading fonts via [fonts].
  static Future<RenderSpec> create(
    PaperFormat paperFormat,
    PdfFontProvider fonts,
  ) async {
    final (regular, bold) = await fonts.both();
    return RenderSpec(
      paperFormat: paperFormat,
      regularFont: regular,
      boldFont: bold,
    );
  }
}
