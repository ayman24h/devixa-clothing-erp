// ===========================================================================
// PrinterAdapter — the boundary between our printing subsystem and the
// platform print API. Business logic depends on THIS interface only, never on
// the `printing` package or on any printer brand.
// ===========================================================================

import 'dart:typed_data';

import 'package:pdf/pdf.dart';

import '../model/printer_profile.dart';
import 'print_types.dart';

abstract class PrinterAdapter {
  const PrinterAdapter();

  /// Enumerate installed printers.
  Future<List<PrinterInfo>> listPrinters();

  /// The OS default printer, if any.
  Future<PrinterInfo?> defaultPrinter();

  /// Print [bytes] to the printer named by [profile], using the EXACT [format]
  /// (derived from the profile's media + printable area). Honours
  /// [PrinterProfile.copies]. Must dispose all native resources.
  Future<PrintResult> printPdf({
    required Uint8List bytes,
    required PrinterProfile profile,
    required PdfPageFormat format,
    required String name,
  });

  /// Show the preview/print dialog for [bytes] at [format].
  Future<PrintResult> previewPdf({
    required Uint8List bytes,
    required PdfPageFormat format,
    required String name,
  });

  /// Share/export the PDF instead of printing.
  Future<PrintResult> sharePdf({
    required Uint8List bytes,
    required String fileName,
  });
}
