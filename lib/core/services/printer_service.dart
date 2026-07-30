import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';

/// خدمة الطباعة (فواتير، إيصالات، باركود).
class PrinterService {
  /// اطبع مستند PDF مع اختيار حجم الصفحة (إن وُجد).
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

  Future<void> shareDocument(pw.Document doc, String fileName) async {
    await Printing.sharePdf(bytes: await doc.save(), filename: fileName);
  }
}
