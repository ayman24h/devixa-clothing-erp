// ===========================================================================
// PaperFormat — the single source of truth for physical media geometry.
//
// A PaperFormat describes ONE physical medium (roll, sheet, or label) in
// millimetres, plus its margins, orientation and whether it is a continuous
// roll. Templates receive a PaperFormat instead of hardcoded dimensions, and
// the PDF layer converts it to a PdfPageFormat at the very last moment.
//
// Design rules enforced here (these are the root-cause fixes):
//   • Continuous rolls (receipts) MUST size their PDF page to the *content*
//     height, never a fixed tall page — otherwise printers feed/cut wrong or
//     run forever. `toPdfPageFormat(contentHeightMm:)` implements this.
//   • Labels/sheets use their exact physical size; borders are owned by the
//     printer's printable area (via the PrinterProfile), so PDF margins can be
//     zero to avoid the "shifted to one side" offset.
//   • No printer-brand logic anywhere. Behaviour is pure geometry + flags.
// ===========================================================================

import 'package:pdf/pdf.dart';

import 'edge_insets_mm.dart';
import 'print_orientation.dart';

class PaperFormat {
  const PaperFormat({
    required this.id,
    required this.name,
    required this.widthMm,
    required this.heightMm,
    this.margins = EdgeInsetsMm.zero,
    this.continuousRoll = false,
    this.orientation = PrintOrientation.portrait,
    this.minRollHeightMm = _defaultMinRollHeightMm,
    this.maxRollHeightMm = _defaultMaxRollHeightMm,
  });

  /// Stable identifier used for persistence and profile references
  /// (e.g. `receipt_80`, `label_50x40`, `a4_portrait`).
  final String id;

  /// Human-readable name (localizable at the UI layer).
  final String name;

  /// Physical width in millimetres (before orientation is applied).
  final double widthMm;

  /// Physical height in millimetres. For a [continuousRoll] this is the
  /// *nominal/fallback* height only; the effective height is content-driven.
  final double heightMm;

  /// Margins in millimetres. Kept at zero for labels/rolls by default so the
  /// printer's printable area is the only border authority.
  final EdgeInsetsMm margins;

  /// True for thermal receipt rolls where the page height must equal the
  /// rendered content height.
  final bool continuousRoll;

  final PrintOrientation orientation;

  /// Clamp bounds for continuous-roll content height (safety against a zero /
  /// runaway height that would make a printer feed forever).
  final double minRollHeightMm;
  final double maxRollHeightMm;

  static const double _defaultMinRollHeightMm = 20;
  static const double _defaultMaxRollHeightMm = 3000; // ~3 m hard ceiling

  /// Effective width after orientation.
  double get effectiveWidthMm =>
      orientation.isLandscape ? heightMm : widthMm;

  /// Effective height after orientation.
  double get effectiveHeightMm =>
      orientation.isLandscape ? widthMm : heightMm;

  /// Convert to a PDF page format.
  ///
  /// For continuous rolls, pass the measured [contentHeightMm] so the produced
  /// page is exactly as tall as the receipt (clamped to
  /// [minRollHeightMm]..[maxRollHeightMm]). Passing null falls back to the
  /// nominal [heightMm] — callers rendering receipts should always measure.
  PdfPageFormat toPdfPageFormat({double? contentHeightMm}) {
    final double widthMmResolved = effectiveWidthMm;

    final double heightMmResolved;
    if (continuousRoll) {
      final double raw = contentHeightMm ?? heightMm;
      heightMmResolved = raw.clamp(minRollHeightMm, maxRollHeightMm).toDouble();
    } else {
      heightMmResolved = effectiveHeightMm;
    }

    return PdfPageFormat(
      widthMmResolved * PdfPageFormat.mm,
      heightMmResolved * PdfPageFormat.mm,
      marginLeft: margins.leftPt,
      marginTop: margins.topPt,
      marginRight: margins.rightPt,
      marginBottom: margins.bottomPt,
    );
  }

  PaperFormat copyWith({
    String? id,
    String? name,
    double? widthMm,
    double? heightMm,
    EdgeInsetsMm? margins,
    bool? continuousRoll,
    PrintOrientation? orientation,
    double? minRollHeightMm,
    double? maxRollHeightMm,
  }) {
    return PaperFormat(
      id: id ?? this.id,
      name: name ?? this.name,
      widthMm: widthMm ?? this.widthMm,
      heightMm: heightMm ?? this.heightMm,
      margins: margins ?? this.margins,
      continuousRoll: continuousRoll ?? this.continuousRoll,
      orientation: orientation ?? this.orientation,
      minRollHeightMm: minRollHeightMm ?? this.minRollHeightMm,
      maxRollHeightMm: maxRollHeightMm ?? this.maxRollHeightMm,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PaperFormat &&
      other.id == id &&
      other.widthMm == widthMm &&
      other.heightMm == heightMm &&
      other.margins == margins &&
      other.continuousRoll == continuousRoll &&
      other.orientation == orientation;

  @override
  int get hashCode => Object.hash(
        id,
        widthMm,
        heightMm,
        margins,
        continuousRoll,
        orientation,
      );

  @override
  String toString() =>
      'PaperFormat($id, ${effectiveWidthMm}x${effectiveHeightMm}mm, '
      'roll:$continuousRoll, ${orientation.value})';
}
