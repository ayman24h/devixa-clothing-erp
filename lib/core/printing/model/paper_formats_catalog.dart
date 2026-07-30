// ===========================================================================
// PaperFormatsCatalog — the built-in, configurable paper formats.
//
// Replaces the old hardcoded `PrintPageFormats`. These are DEFAULTS/templates;
// custom sizes can be created at runtime via `PaperFormat(...)` and persisted
// in a PrinterProfile. No dimension is hardcoded inside a template anymore.
// ===========================================================================

import 'edge_insets_mm.dart';
import 'paper_format.dart';
import 'print_orientation.dart';

class PaperFormatsCatalog {
  PaperFormatsCatalog._();

  // ---- Thermal receipt rolls (content-driven height) ----------------------

  static const PaperFormat receipt58 = PaperFormat(
    id: 'receipt_58',
    name: '58mm Receipt',
    widthMm: 58,
    heightMm: 100, // nominal fallback only; real height is measured
    margins: EdgeInsetsMm.symmetric(horizontal: 2, vertical: 3),
    continuousRoll: true,
  );

  static const PaperFormat receipt80 = PaperFormat(
    id: 'receipt_80',
    name: '80mm Receipt',
    widthMm: 80,
    heightMm: 120, // nominal fallback only; real height is measured
    margins: EdgeInsetsMm.symmetric(horizontal: 3, vertical: 4),
    continuousRoll: true,
  );

  // ---- Sheets --------------------------------------------------------------

  static const PaperFormat a4Portrait = PaperFormat(
    id: 'a4_portrait',
    name: 'A4 Portrait',
    widthMm: 210,
    heightMm: 297,
    margins: EdgeInsetsMm.all(12),
  );

  static const PaperFormat a4Landscape = PaperFormat(
    id: 'a4_landscape',
    name: 'A4 Landscape',
    widthMm: 210,
    heightMm: 297,
    margins: EdgeInsetsMm.all(12),
    orientation: PrintOrientation.landscape,
  );

  // ---- Labels (zero PDF margin: border owned by printer printable area) ---

  static const PaperFormat label40x30 = PaperFormat(
    id: 'label_40x30',
    name: '40×30 Label',
    widthMm: 40,
    heightMm: 30,
  );

  static const PaperFormat label50x40 = PaperFormat(
    id: 'label_50x40',
    name: '50×40 Label',
    widthMm: 50,
    heightMm: 40,
  );

  static const PaperFormat label60x40 = PaperFormat(
    id: 'label_60x40',
    name: '60×40 Label',
    widthMm: 60,
    heightMm: 40,
  );

  static const PaperFormat label100x150 = PaperFormat(
    id: 'label_100x150',
    name: '100×150 Label',
    widthMm: 100,
    heightMm: 150,
  );

  /// All built-in formats, keyed by their stable id.
  static const List<PaperFormat> all = [
    receipt58,
    receipt80,
    a4Portrait,
    a4Landscape,
    label40x30,
    label50x40,
    label60x40,
    label100x150,
  ];

  /// Look up a built-in format by id, or null if it is a custom size.
  static PaperFormat? byId(String id) {
    for (final f in all) {
      if (f.id == id) return f;
    }
    return null;
  }
}
