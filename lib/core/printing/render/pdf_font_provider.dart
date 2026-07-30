// ===========================================================================
// PdfFontProvider — instance façade over the offline-first AppPdfFonts loader.
//
// Single responsibility: font acquisition for the RenderSpec. Kept as an
// injectable class (registered in DI) so renderers/tests can receive a font
// source without importing the static loader directly. All actual loading and
// caching lives in AppPdfFonts, which reads the BUNDLED Cairo TTFs
// (offline-safe) — no per-document network fetch.
// ===========================================================================

import 'package:pdf/widgets.dart' as pw;

import 'pdf_fonts.dart';

class PdfFontProvider {
  PdfFontProvider();

  Future<pw.Font> regular() => AppPdfFonts.regular();

  Future<pw.Font> bold() => AppPdfFonts.bold();

  /// Load both fonts (used when building a RenderSpec).
  Future<(pw.Font regular, pw.Font bold)> both() => AppPdfFonts.both();
}
