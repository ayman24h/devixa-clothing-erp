// ===========================================================================
// Dynamic ReportRenderer — Inventory, Financial, and Generic ERP Reports.
//
// Full support for all 4 visibility toggles (Header Logo, QR Code, Timestamp, Page Numbers).
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../engine/dynamic_layout_engine.dart';
import '../print_data_models.dart';
import 'document_renderer.dart';
import 'pdf_widgets.dart';
import 'render_spec.dart';

class ReportRenderer extends DocumentRenderer<ERPReportPrintData> {
  const ReportRenderer({
    DynamicLayoutEngine layoutEngine = const DynamicLayoutEngine(),
  }) : _layoutEngine = layoutEngine;

  final DynamicLayoutEngine _layoutEngine;

  @override
  Future<pw.Document> render(ERPReportPrintData data, RenderSpec spec) async {
    final doc = pw.Document();
    final pf = spec.paperFormat;
    final mode = _layoutEngine.resolveLayoutMode(
      PrintDocumentType.genericReport,
      pf,
    );

    if (pf.continuousRoll) {
      final double estHeight = (data.rows.length * 15.0) + (data.summaryMetrics.length * 20.0) + 120.0;
      doc.addPage(
        pw.Page(
          pageFormat: pf.toPdfPageFormat(contentHeightMm: estHeight),
          theme: spec.theme,
          textDirection: pw.TextDirection.rtl,
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: _buildSections(data, spec, mode, isRoll: true),
          ),
        ),
      );
    } else {
      doc.addPage(
        pw.MultiPage(
          pageFormat: pf.toPdfPageFormat(),
          theme: spec.theme,
          textDirection: pw.TextDirection.rtl,
          header: (context) => _buildHeader(data, spec, isCompact: false),
          footer: (context) => ERPPrintComponents.footer(
            boldFont: spec.boldFont,
            theme: spec.printTheme,
            settings: spec.appSettings,
            customNote: spec.templateConfig?.customFooterNote,
            showTimestamp: spec.templateConfig?.showPrintTimestamp ?? true,
            showPageNumbers: spec.templateConfig?.showPageNumbers ?? true,
            currentPage: context.pageNumber,
            totalPages: context.pagesCount,
          ),
          build: (context) => _buildSections(data, spec, mode, isRoll: false),
        ),
      );
    }
    return doc;
  }

  pw.Widget _buildHeader(ERPReportPrintData data, RenderSpec spec, {required bool isCompact}) {
    return pw.Column(
      children: [
        ERPPrintComponents.companyHeader(
          settings: spec.appSettings,
          fallbackName: data.companyName,
          boldFont: spec.boldFont,
          theme: spec.printTheme,
          logoImage: spec.logoImage,
          showLogo: spec.templateConfig?.showHeaderLogo ?? true,
          isCompact: isCompact,
        ),
        pw.SizedBox(height: 4),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: pw.BoxDecoration(
            color: spec.printTheme.headerFillColor,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
          ),
          child: pw.Column(
            children: [
              pw.Text(
                data.title,
                style: ERPPrintComponents.boldText(
                  spec.boldFont,
                  fontSize: isCompact ? PdfTypography.section : PdfTypography.title,
                  color: spec.printTheme.headerTextColor == PdfColors.white
                      ? PdfColors.white
                      : spec.printTheme.primaryColor,
                  extraBold: true,
                ),
              ),
              if (data.subtitle != null && data.subtitle!.isNotEmpty) ...[
                pw.SizedBox(height: 2),
                pw.Text(
                  data.subtitle!,
                  style: ERPPrintComponents.boldText(
                    spec.boldFont,
                    fontSize: PdfTypography.small,
                    color: spec.printTheme.headerTextColor == PdfColors.white
                        ? PdfColors.white
                        : spec.printTheme.textMutedColor,
                  ),
                ),
              ],
            ],
          ),
        ),
        pw.SizedBox(height: 4),
      ],
    );
  }

  List<pw.Widget> _buildSections(
    ERPReportPrintData data,
    RenderSpec spec,
    RenderLayoutMode mode, {
    required bool isRoll,
  }) {
    final List<pw.Widget> widgets = [];
    final bold = spec.boldFont;
    final theme = spec.printTheme;

    if (isRoll) {
      widgets.add(_buildHeader(data, spec, isCompact: true));
    }

    if (data.summaryMetrics.isNotEmpty) {
      widgets.add(
        ERPPrintComponents.summaryCardsRow(
          metrics: data.summaryMetrics.map((m) => {'label': m.label, 'value': m.value}).toList(),
          boldFont: bold,
          theme: theme,
        ),
      );
      widgets.add(pw.SizedBox(height: 6));
    }

    if (data.rows.isNotEmpty) {
      if (mode == RenderLayoutMode.erpTable && !isRoll) {
        widgets.add(_buildReportTable(data, spec));
      } else {
        widgets.add(
          pw.Text(
            'تفاصيل التقرير (${data.rows.length}):',
            style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.section, color: theme.primaryColor),
          ),
        );
        widgets.add(pw.SizedBox(height: 3));
        for (final row in data.rows) {
          final title = row.isNotEmpty ? row.first : '-';
          final val = row.length > 1 ? row.last : '-';
          final sub = row.length > 2 ? row.sublist(1, row.length - 1).join(' | ') : '';
          widgets.add(
            ERPPrintComponents.itemCard(
              title: title,
              total: val,
              metaInfo: sub,
              boldFont: bold,
              theme: theme,
            ),
          );
        }
      }
    }

    if (data.totalsRow != null && data.totalsRow!.isNotEmpty && mode == RenderLayoutMode.erpTable) {
      widgets.add(pw.SizedBox(height: 6));
      widgets.add(
        ERPPrintComponents.grandTotalBox(
          label: 'الإجمالي الكلي للتقرير:',
          amount: data.totalsRow!.last,
          boldFont: bold,
          theme: theme,
        ),
      );
    }

    if (data.notes != null && data.notes!.isNotEmpty) {
      widgets.add(ERPPrintComponents.dashedDivider(color: theme.borderColor));
      widgets.add(
        pw.Text(
          'ملاحظات التقرير: ${data.notes!}',
          style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.small, color: theme.textMutedColor),
        ),
      );
    }

    // Optional QR Code
    final showQR = spec.templateConfig?.showQRCode ?? true;
    if (showQR) {
      widgets.add(pw.SizedBox(height: 6));
      widgets.add(
        pw.Center(
          child: pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: '${data.companyName} | ${data.title}',
            width: isRoll ? 55 : 70,
            height: isRoll ? 55 : 70,
          ),
        ),
      );
    }

    if (isRoll) {
      widgets.add(pw.SizedBox(height: 6));
      widgets.add(
        ERPPrintComponents.footer(
          boldFont: bold,
          theme: theme,
          settings: spec.appSettings,
          customNote: spec.templateConfig?.customFooterNote,
          showTimestamp: spec.templateConfig?.showPrintTimestamp ?? true,
          showPageNumbers: spec.templateConfig?.showPageNumbers ?? true,
        ),
      );
    }

    return widgets;
  }

  pw.Widget _buildReportTable(ERPReportPrintData data, RenderSpec spec) {
    final bold = spec.boldFont;
    final theme = spec.printTheme;

    final tableData = List<List<String>>.from(data.rows);
    if (data.totalsRow != null && data.totalsRow!.isNotEmpty) {
      tableData.add(data.totalsRow!);
    }

    return pw.TableHelper.fromTextArray(
      headers: data.columns,
      data: tableData,
      border: pw.TableBorder.all(color: theme.borderColor, width: 0.5),
      headerStyle: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.tableHeader, color: theme.headerTextColor),
      headerDecoration: pw.BoxDecoration(color: theme.headerFillColor),
      cellStyle: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.item, color: theme.textColor),
      cellAlignment: pw.Alignment.centerRight,
      headerAlignment: pw.Alignment.centerRight,
    );
  }
}
