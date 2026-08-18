import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../app/app_initializer.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/printing/print_page_formats.dart';
import '../../../../core/printing/render/pdf_font_provider.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../database/app_database.dart';

/// Utility for building and printing Z-Report thermal receipts (80mm).
class ZReportPrinter {
  ZReportPrinter._();

  static Future<Uint8List> generatePdfBytes({
    required Shift shift,
    required String companyName,
    String? cashierName,
    String? branchName,
  }) async {
    final fontProvider = sl<PdfFontProvider>();
    final (regularFont, boldFont) = await fontProvider.both();

    final doc = pw.Document();

    final startTimeStr = Formatters.dateTime(shift.startTime);
    final endTimeStr = shift.endTime != null ? Formatters.dateTime(shift.endTime!) : Formatters.dateTime(DateTime.now());
    final startingCashStr = Formatters.currency(shift.startingCash);
    final salesCashStr = Formatters.currency(shift.totalSalesCash);
    final expensesCashStr = Formatters.currency(shift.totalExpensesCash);
    final expectedCashStr = Formatters.currency(shift.expectedCash);
    final actualCash = shift.actualCash ?? 0.0;
    final actualCashStr = Formatters.currency(actualCash);
    final diff = shift.difference ?? (actualCash - shift.expectedCash);
    final diffStr = Formatters.currency(diff.abs());

    doc.addPage(
      pw.Page(
        pageFormat: PrintPageFormats.receipt80,
        margin: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        build: (pw.Context context) {
          return pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                // Header
                pw.Center(
                  child: pw.Text(
                    companyName.isNotEmpty ? companyName : AppConstants.appName,
                    style: pw.TextStyle(
                      font: boldFont,
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                if (branchName != null && branchName.isNotEmpty)
                  pw.Center(
                    child: pw.Text(
                      'فرع: $branchName',
                      style: pw.TextStyle(font: regularFont, fontSize: 9),
                    ),
                  ),
                pw.SizedBox(height: 4),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 3),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      'تقرير إغلاق الوردية (Z-Report)',
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(height: 6),
                _dashedDivider(),

                // Shift Metadata
                _kvRow('رقم الوردية:', shift.shiftNumber, regularFont, boldFont),
                _kvRow('الكاشير:', cashierName ?? 'المستخدم #${shift.userId ?? 1}', regularFont, boldFont),
                _kvRow('وقت البدء:', startTimeStr, regularFont, regularFont),
                _kvRow('وقت الإغلاق:', endTimeStr, regularFont, regularFont),
                _dashedDivider(),

                // Financial Summary
                _kvRow('العهدة الافتتاحية:', startingCashStr, regularFont, boldFont),
                _kvRow('+ مبيعات نقدية:', salesCashStr, regularFont, boldFont),
                _kvRow('- مصروفات نقدية:', expensesCashStr, regularFont, boldFont),
                _solidDivider(),
                _kvRow('النقدية المتوقعة بالدرج:', expectedCashStr, boldFont, boldFont, isLarge: true),
                _kvRow('النقدية الفعلية بعد الجرد:', actualCashStr, boldFont, boldFont, isLarge: true),
                _solidDivider(),

                // Discrepancy Status
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey600, width: 0.5),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        diff == 0
                            ? 'مطابق تماماً'
                            : (diff > 0 ? 'زيادة: $diffStr' : 'عجز: $diffStr'),
                        style: pw.TextStyle(font: boldFont, fontSize: 10, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        'حالة المطابقة:',
                        style: pw.TextStyle(font: regularFont, fontSize: 10),
                      ),
                    ],
                  ),
                ),

                if (shift.notes != null && shift.notes!.isNotEmpty) ...[
                  pw.SizedBox(height: 6),
                  pw.Text('ملاحظات التقفيل:', style: pw.TextStyle(font: boldFont, fontSize: 9)),
                  pw.Text(shift.notes!, style: pw.TextStyle(font: regularFont, fontSize: 8)),
                ],

                pw.SizedBox(height: 10),
                _dashedDivider(),

                // Signatures
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      children: [
                        pw.Text('توقيع الكاشير', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                        pw.SizedBox(height: 20),
                        pw.Text('....................', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Text('توقيع المشرف', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                        pw.SizedBox(height: 20),
                        pw.Text('....................', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Center(
                  child: pw.Text(
                    'تاريخ الطباعة: ${Formatters.dateTime(DateTime.now())}',
                    style: pw.TextStyle(font: regularFont, fontSize: 7, color: PdfColors.grey700),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    return doc.save();
  }

  /// Directly displays print preview and sends to thermal printer.
  static Future<void> printZReport(
    BuildContext context, {
    required Shift shift,
    required String companyName,
    String? cashierName,
    String? branchName,
  }) async {
    final pdfBytes = await generatePdfBytes(
      shift: shift,
      companyName: companyName,
      cashierName: cashierName,
      branchName: branchName,
    );

    await Printing.layoutPdf(
      name: 'Z-Report-${shift.shiftNumber}',
      format: PrintPageFormats.receipt80,
      onLayout: (_) async => pdfBytes,
    );
  }

  static pw.Widget _kvRow(String label, String value, pw.Font labelFont, pw.Font valFont, {bool isLarge = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(font: valFont, fontSize: isLarge ? 10 : 8.5),
          ),
          pw.Text(
            label,
            style: pw.TextStyle(font: labelFont, fontSize: isLarge ? 10 : 8.5),
          ),
        ],
      ),
    );
  }

  static pw.Widget _dashedDivider() => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          children: List.generate(
            28,
            (_) => pw.Expanded(
              child: pw.Container(
                height: 0.5,
                color: PdfColors.grey500,
                margin: const pw.EdgeInsets.symmetric(horizontal: 0.5),
              ),
            ),
          ),
        ),
      );

  static pw.Widget _solidDivider() => pw.Container(
        height: 0.8,
        color: PdfColors.grey800,
        margin: const pw.EdgeInsets.symmetric(vertical: 3),
      );
}
