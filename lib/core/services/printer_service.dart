import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// PDF Document printing and system printer dispatch service.
class PrinterService {
  /// Sends a PDF document to physical printer or preview dialog.
  Future<void> printDocument(pw.Document doc, {PdfPageFormat? format}) async {
    if (format != null) {
      await Printing.layoutPdf(
        format: format,
        onLayout: (PdfPageFormat _) async => doc.save(),
      );
    } else {
      await Printing.layoutPdf(onLayout: (PdfPageFormat _) async => doc.save());
    }
  }

  /// Exports and shares PDF document bytes via system share dialog.
  Future<void> shareDocument(pw.Document doc, String fileName) async {
    await Printing.sharePdf(bytes: await doc.save(), filename: fileName);
  }
}

