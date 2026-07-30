// ===========================================================================
// Print pipeline shared types: destination, printer info, and result.
// ===========================================================================

/// Where a print job should go.
enum PrintDestination {
  /// Send straight to the resolved printer (no dialog).
  directPrint,

  /// Show the OS/preview dialog (used by "Preview Before Print").
  preview,

  /// Export/share the PDF instead of printing (fallback / debugging).
  share,
}

/// A discovered physical printer, mapped from the platform layer so the rest
/// of the app never depends on the printing package's types.
class PrinterInfo {
  const PrinterInfo({
    required this.name,
    required this.url,
    this.model,
    this.location,
    this.isDefault = false,
    this.isAvailable = true,
  });

  final String name;
  final String url;
  final String? model;
  final String? location;
  final bool isDefault;
  final bool isAvailable;

  @override
  String toString() => 'PrinterInfo($name, default:$isDefault)';
}

/// Outcome of a print operation. Never throws across the boundary.
class PrintResult {
  const PrintResult._({required this.success, this.message});

  const PrintResult.success() : this._(success: true);
  const PrintResult.failure(String message)
      : this._(success: false, message: message);

  final bool success;
  final String? message;
}
