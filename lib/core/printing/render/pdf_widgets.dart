// ===========================================================================
// PdfTypography & ERPPrintComponents — Shared Reusable Layout Components.
//
// Enforces:
//   1. Bold Typography by Default (zero thin/faint text).
//   2. Dynamic Company Header with real-time showHeaderLogo toggle support.
//   3. Dynamic Footer with real-time showPrintTimestamp and showPageNumbers toggles
//      strictly positioned at the VERY BOTTOM of the document in BOLD BLACK text.
//   4. Text sanitization stripping unicode non-breaking spaces (\u202F, \u00A0)
//      to eliminate square box character (tofu) rendering artifacts.
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../features/settings/domain/entities/settings_entities.dart';
import '../model/erp_print_theme.dart';

class PdfTypography {
  PdfTypography._();

  static const double company = 15;
  static const double title = 12;
  static const double section = 11;
  static const double tableHeader = 10;
  static const double kv = 9.5;
  static const double item = 9.5;
  static const double itemSerial = 8;
  static const double total = 11;
  static const double grandTotal = 14;
  static const double itemMeta = 8.5;
  static const double footer = 8.5;
  static const double small = 8;
  static const double leading = 1.4;
}

class ERPPrintComponents {
  ERPPrintComponents._();

  /// Sanitize text for PDF rendering to eliminate square box character artifacts (\u202F, \u00A0, etc.)
  static String clean(String input) {
    return input
        .replaceAll('\u202F', ' ')
        .replaceAll('\u00A0', ' ')
        .replaceAll('\u200F', '')
        .replaceAll('\u200E', '')
        .replaceAll('\uFEFF', '')
        .trim();
  }

  /// Build a standard bold text style adhering to [ERPPrintTheme].
  static pw.TextStyle boldText(
    pw.Font font, {
    double fontSize = PdfTypography.item,
    PdfColor? color,
    double fontScale = 1.0,
    bool extraBold = false,
  }) {
    return pw.TextStyle(
      font: font,
      fontSize: fontSize * fontScale,
      fontWeight: extraBold ? pw.FontWeight.bold : pw.FontWeight.bold,
      color: color ?? PdfColors.black,
    );
  }

  /// Solid Divider
  static pw.Widget divider({PdfColor? color, double height = 1.0}) {
    return pw.Container(
      height: height,
      color: color ?? PdfColors.grey400,
      margin: const pw.EdgeInsets.symmetric(vertical: 4),
    );
  }

  /// Dashed Divider for receipts
  static pw.Widget dashedDivider({PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        children: List.generate(
          35,
          (_) => pw.Expanded(
            child: pw.Container(
              height: 0.8,
              color: color ?? PdfColors.grey600,
              margin: const pw.EdgeInsets.symmetric(horizontal: 0.5),
            ),
          ),
        ),
      ),
    );
  }

  /// Key-Value row with bold text and sanitization
  static pw.Widget kvRow(
    String label,
    String value,
    pw.Font font, {
    ERPPrintTheme theme = ERPPrintTheme.classicMonochrome,
    double fontSize = PdfTypography.kv,
    bool isTotal = false,
    bool isHighlight = false,
  }) {
    final style = boldText(
      font,
      fontSize: fontSize,
      color: isTotal ? theme.primaryColor : PdfColors.black,
      fontScale: theme.fontScale,
      extraBold: true,
    );

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(clean(value), style: style, textDirection: pw.TextDirection.rtl),
          pw.Text(clean(label), style: style, textDirection: pw.TextDirection.rtl),
        ],
      ),
    );
  }

  /// Company Header — Dynamic loading with showLogo toggle support & emblem fallback.
  static pw.Widget companyHeader({
    required AppSettingsEntity? settings,
    required String fallbackName,
    required pw.Font boldFont,
    required ERPPrintTheme theme,
    pw.MemoryImage? logoImage,
    bool showLogo = true,
    bool isCompact = false,
  }) {
    final name = (settings?.companyName != null && settings!.companyName.trim().isNotEmpty)
        ? settings.companyName.trim()
        : fallbackName;

    final commReg = settings?.commercialRegister?.trim();

    return pw.Column(
      children: [
        if (showLogo) ...[
          if (logoImage != null)
            pw.Container(
              height: isCompact ? 35 : 45,
              alignment: pw.Alignment.center,
              child: pw.Image(logoImage),
            )
          else
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              margin: const pw.EdgeInsets.only(bottom: 4),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: theme.primaryColor, width: 1.5),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
              ),
              child: pw.Text(
                clean(name),
                style: boldText(
                  boldFont,
                  fontSize: isCompact ? 10 : 12,
                  color: theme.primaryColor,
                  extraBold: true,
                ),
              ),
            ),
          pw.SizedBox(height: 3),
        ],
        pw.Text(
          clean(name),
          textAlign: pw.TextAlign.center,
          textDirection: pw.TextDirection.rtl,
          style: boldText(
            boldFont,
            fontSize: isCompact ? PdfTypography.title : PdfTypography.company,
            color: theme.primaryColor,
            fontScale: theme.fontScale,
            extraBold: true,
          ),
        ),
        if (commReg != null && commReg.isNotEmpty) ...[
          pw.SizedBox(height: 2),
          pw.Text(
            clean('س.ت: $commReg'),
            textAlign: pw.TextAlign.center,
            textDirection: pw.TextDirection.rtl,
            style: boldText(
              boldFont,
              fontSize: PdfTypography.small,
              color: PdfColors.black,
              fontScale: theme.fontScale,
              extraBold: true,
            ),
          ),
        ],
      ],
    );
  }

  /// Highlight Box for Grand Total / Net Payable
  static pw.Widget grandTotalBox({
    required String label,
    required String amount,
    required pw.Font boldFont,
    required ERPPrintTheme theme,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.symmetric(vertical: 4),
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        color: theme.headerFillColor,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        border: pw.Border.all(color: theme.borderColor, width: 1.0),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            clean(amount),
            textDirection: pw.TextDirection.rtl,
            style: boldText(
              boldFont,
              fontSize: PdfTypography.grandTotal,
              color: theme.headerTextColor == PdfColors.white ? PdfColors.white : theme.primaryColor,
              fontScale: theme.fontScale,
              extraBold: true,
            ),
          ),
          pw.Text(
            clean(label),
            textDirection: pw.TextDirection.rtl,
            style: boldText(
              boldFont,
              fontSize: PdfTypography.title,
              color: theme.headerTextColor == PdfColors.white ? PdfColors.white : theme.primaryColor,
              fontScale: theme.fontScale,
              extraBold: true,
            ),
          ),
        ],
      ),
    );
  }

  /// Summary Metric Cards Row
  static pw.Widget summaryCardsRow({
    required List<Map<String, String>> metrics,
    required pw.Font boldFont,
    required ERPPrintTheme theme,
  }) {
    return pw.Row(
      children: metrics.map((m) {
        return pw.Expanded(
          child: pw.Container(
            margin: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            padding: const pw.EdgeInsets.all(6),
            decoration: pw.BoxDecoration(
              color: theme.highlightFillColor,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
              border: pw.Border.all(color: theme.borderColor, width: 0.8),
            ),
            child: pw.Column(
              children: [
                pw.Text(
                  clean(m['label'] ?? ''),
                  textAlign: pw.TextAlign.center,
                  textDirection: pw.TextDirection.rtl,
                  style: boldText(
                    boldFont,
                    fontSize: PdfTypography.small,
                    color: PdfColors.black,
                    fontScale: theme.fontScale,
                    extraBold: true,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  clean(m['value'] ?? ''),
                  textAlign: pw.TextAlign.center,
                  textDirection: pw.TextDirection.rtl,
                  style: boldText(
                    boldFont,
                    fontSize: PdfTypography.section,
                    color: theme.primaryColor,
                    fontScale: theme.fontScale,
                    extraBold: true,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Stacked item card layout for Thermal 58mm / 80mm receipts
  static pw.Widget itemCard({
    required String title,
    required String total,
    required String metaInfo,
    String? serial,
    required pw.Font boldFont,
    required ERPPrintTheme theme,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: theme.borderColor, width: 0.4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(
            clean(title),
            textDirection: pw.TextDirection.rtl,
            style: boldText(
              boldFont,
              fontSize: PdfTypography.item,
              color: PdfColors.black,
              fontScale: theme.fontScale,
              extraBold: true,
            ),
            maxLines: 2,
          ),
          if (serial != null && serial.isNotEmpty) ...[
            pw.SizedBox(height: 1),
            pw.Text(
              clean('سيريال: $serial'),
              textDirection: pw.TextDirection.rtl,
              style: boldText(
                boldFont,
                fontSize: PdfTypography.itemSerial,
                color: PdfColors.black,
                fontScale: theme.fontScale,
                extraBold: true,
              ),
            ),
          ],
          pw.SizedBox(height: 2),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                clean(total),
                textDirection: pw.TextDirection.rtl,
                style: boldText(
                  boldFont,
                  fontSize: PdfTypography.item,
                  color: theme.primaryColor,
                  fontScale: theme.fontScale,
                  extraBold: true,
                ),
              ),
              pw.Text(
                clean(metaInfo),
                textDirection: pw.TextDirection.rtl,
                style: boldText(
                  boldFont,
                  fontSize: PdfTypography.small,
                  color: PdfColors.black,
                  fontScale: theme.fontScale,
                  extraBold: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Dynamic Footer Component respecting showTimestamp & showPageNumbers toggles in real time.
  static pw.Widget footer({
    required pw.Font boldFont,
    required ERPPrintTheme theme,
    AppSettingsEntity? settings,
    String? customNote,
    bool showTimestamp = true,
    bool showPageNumbers = true,
    int? currentPage,
    int? totalPages,
  }) {
    final now = DateTime.now();
    final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final address = settings?.address?.trim();
    final phone = settings?.phone?.trim();

    final List<String> contactInfo = [];
    if (address != null && address.isNotEmpty) contactInfo.add('العنوان: $address');
    if (phone != null && phone.isNotEmpty) contactInfo.add('الهاتف: $phone');

    return pw.Column(
      children: [
        dashedDivider(color: theme.borderColor),
        if (contactInfo.isNotEmpty) ...[
          pw.Text(
            clean(contactInfo.join(' | ')),
            textAlign: pw.TextAlign.center,
            textDirection: pw.TextDirection.rtl,
            style: boldText(
              boldFont,
              fontSize: PdfTypography.kv,
              color: PdfColors.black,
              fontScale: theme.fontScale,
              extraBold: true,
            ),
          ),
          pw.SizedBox(height: 3),
        ],
        if (customNote != null && customNote.isNotEmpty) ...[
          pw.Text(
            clean(customNote),
            textAlign: pw.TextAlign.center,
            textDirection: pw.TextDirection.rtl,
            style: boldText(
              boldFont,
              fontSize: PdfTypography.small,
              color: PdfColors.black,
              fontScale: theme.fontScale,
              extraBold: true,
            ),
          ),
          pw.SizedBox(height: 3),
        ],
        pw.Text(
          'شكراً لتعاملكم معنا',
          textAlign: pw.TextAlign.center,
          textDirection: pw.TextDirection.rtl,
          style: boldText(
            boldFont,
            fontSize: PdfTypography.section,
            color: PdfColors.black,
            fontScale: theme.fontScale,
            extraBold: true,
          ),
        ),
        if (showTimestamp || showPageNumbers) ...[
          pw.SizedBox(height: 2),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              if (showPageNumbers && currentPage != null && totalPages != null)
                pw.Text(
                  clean('صفحة $currentPage من $totalPages'),
                  textDirection: pw.TextDirection.rtl,
                  style: boldText(
                    boldFont,
                    fontSize: PdfTypography.small,
                    color: PdfColors.black,
                    fontScale: theme.fontScale,
                    extraBold: true,
                  ),
                )
              else
                pw.SizedBox(),
              if (showTimestamp)
                pw.Text(
                  clean('تاريخ الطباعة: $dateStr'),
                  textDirection: pw.TextDirection.rtl,
                  style: boldText(
                    boldFont,
                    fontSize: PdfTypography.small,
                    color: PdfColors.black,
                    fontScale: theme.fontScale,
                    extraBold: true,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
