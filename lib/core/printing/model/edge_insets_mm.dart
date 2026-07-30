// ===========================================================================
// EdgeInsetsMm — framework-independent margins expressed in millimetres.
//
// The printing domain must not depend on Flutter's `EdgeInsets` (which is a
// UI/rendering type). Margins here are pure data measured in millimetres and
// converted to PDF points only at the PDF boundary.
// ===========================================================================

import 'package:pdf/pdf.dart';

/// Immutable margins in millimetres.
class EdgeInsetsMm {
  const EdgeInsetsMm({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });

  const EdgeInsetsMm.all(double value)
      : left = value,
        top = value,
        right = value,
        bottom = value;

  const EdgeInsetsMm.symmetric({double horizontal = 0, double vertical = 0})
      : left = horizontal,
        right = horizontal,
        top = vertical,
        bottom = vertical;

  static const EdgeInsetsMm zero = EdgeInsetsMm();

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get horizontal => left + right;
  double get vertical => top + bottom;

  /// Convert to PDF points (1 mm == [PdfPageFormat.mm] points).
  double get leftPt => left * PdfPageFormat.mm;
  double get topPt => top * PdfPageFormat.mm;
  double get rightPt => right * PdfPageFormat.mm;
  double get bottomPt => bottom * PdfPageFormat.mm;

  EdgeInsetsMm copyWith({
    double? left,
    double? top,
    double? right,
    double? bottom,
  }) {
    return EdgeInsetsMm(
      left: left ?? this.left,
      top: top ?? this.top,
      right: right ?? this.right,
      bottom: bottom ?? this.bottom,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is EdgeInsetsMm &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'EdgeInsetsMm(l:$left, t:$top, r:$right, b:$bottom)';
}
