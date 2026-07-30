// ===========================================================================
// PrintOrientation — page orientation, independent of any printer or template.
// ===========================================================================

/// Orientation of a [PaperFormat] when rendered to PDF.
enum PrintOrientation {
  portrait,
  landscape;

  bool get isLandscape => this == PrintOrientation.landscape;

  /// Stable string used for persistence (Drift) and profile serialization.
  String get value => name;

  static PrintOrientation fromValue(String? value) {
    return PrintOrientation.values.firstWhere(
      (o) => o.value == value,
      orElse: () => PrintOrientation.portrait,
    );
  }
}
