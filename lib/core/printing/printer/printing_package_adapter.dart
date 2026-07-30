// ===========================================================================
// PrintingPackageAdapter — the ONLY place that talks to `package:printing`
// (which bridges to the Windows print API). Implements PrinterAdapter.
//
// Root-cause fixes implemented here:
//   • Uses Printing.directPrintPdf to a RESOLVED printer with our EXACT
//     PdfPageFormat — we never ignore/mismatch the target media (the cause of
//     "shifted to one side" and endless feed via layoutPdf's default path).
//   • onLayout returns the same bytes for the requested format; we do not
//     re-negotiate or rescale.
//   • Honours copies by issuing sequential, awaited jobs (each completes and
//     releases its spool handle before the next — no leaked jobs).
//   • Falls back to the dialog (layoutPdf) only when the named printer cannot
//     be resolved, so printing still works while a profile is misconfigured.
// ===========================================================================

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../model/printer_profile.dart';
import 'print_types.dart';
import 'printer_adapter.dart';

class PrintingPackageAdapter extends PrinterAdapter {
  const PrintingPackageAdapter();

  @override
  Future<List<PrinterInfo>> listPrinters() async {
    final printers = await Printing.listPrinters();
    return printers.map(_mapPrinter).toList();
  }

  @override
  Future<PrinterInfo?> defaultPrinter() async {
    final printers = await Printing.listPrinters();
    for (final p in printers) {
      if (p.isDefault) return _mapPrinter(p);
    }
    return null;
  }

  @override
  Future<PrintResult> printPdf({
    required Uint8List bytes,
    required PrinterProfile profile,
    required PdfPageFormat format,
    required String name,
  }) async {
    try {
      final target = await _resolvePrinter(profile.printerName);

      // No matching printer -> fall back to the dialog so the user can choose.
      if (target == null) {
        final ok = await Printing.layoutPdf(
          name: name,
          format: format,
          onLayout: (_) async => bytes,
        );
        return ok
            ? const PrintResult.success()
            : const PrintResult.failure('تم إلغاء الطباعة');
      }

      final int copies = profile.copies < 1 ? 1 : profile.copies;
      for (var i = 0; i < copies; i++) {
        final ok = await Printing.directPrintPdf(
          printer: target,
          name: name,
          format: format,
          onLayout: (_) async => bytes,
        );
        if (!ok) {
          return PrintResult.failure(
            'تعذّرت الطباعة على «${profile.printerName}» (نسخة ${i + 1})',
          );
        }
      }
      return const PrintResult.success();
    } catch (e) {
      return PrintResult.failure('فشل إرسال أمر الطباعة: $e');
    }
  }

  @override
  Future<PrintResult> previewPdf({
    required Uint8List bytes,
    required PdfPageFormat format,
    required String name,
  }) async {
    try {
      final ok = await Printing.layoutPdf(
        name: name,
        format: format,
        onLayout: (_) async => bytes,
      );
      return ok
          ? const PrintResult.success()
          : const PrintResult.failure('تم إلغاء المعاينة');
    } catch (e) {
      return PrintResult.failure('فشل عرض المعاينة: $e');
    }
  }

  @override
  Future<PrintResult> sharePdf({
    required Uint8List bytes,
    required String fileName,
  }) async {
    try {
      await Printing.sharePdf(bytes: bytes, filename: fileName);
      return const PrintResult.success();
    } catch (e) {
      return PrintResult.failure('فشل مشاركة الملف: $e');
    }
  }

  /// Resolve a [Printer] by matching the stored printer name against the
  /// installed printers (by name or url). Returns null when not found.
  Future<Printer?> _resolvePrinter(String printerName) async {
    if (printerName.trim().isEmpty) return null;
    final printers = await Printing.listPrinters();
    for (final p in printers) {
      if (p.name == printerName || p.url == printerName) return p;
    }
    return null;
  }

  PrinterInfo _mapPrinter(Printer p) => PrinterInfo(
        name: p.name,
        url: p.url,
        model: p.model,
        location: p.location,
        isDefault: p.isDefault,
        isAvailable: p.isAvailable,
      );
}
