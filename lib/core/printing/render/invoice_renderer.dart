// ===========================================================================
// Dynamic InvoiceRenderer — Sales and Purchase Invoices across Sheet & Thermal.
//
// Features:
//   1. Sheet Layout (A4 Portrait / Landscape): Wide ERP Table with alternating fills.
//   2. Thermal POS Layout (80mm / 58mm): Stacked card items with item serials.
//   3. Smart Discount rendering: Discount row is ONLY rendered when discount > 0,
//      and displays BEFORE the total net amount.
//   4. Supports all 4 visibility toggles (Header Logo, QR Code, Timestamp, Page Numbers).
// ===========================================================================

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../engine/dynamic_layout_engine.dart';
import '../print_data_models.dart';
import 'document_renderer.dart';
import 'pdf_widgets.dart';
import 'render_spec.dart';

class InvoiceRenderer extends DocumentRenderer<InvoicePrintData> {
  const InvoiceRenderer({
    DynamicLayoutEngine layoutEngine = const DynamicLayoutEngine(),
  }) : _layoutEngine = layoutEngine;

  final DynamicLayoutEngine _layoutEngine;

  @override
  Future<pw.Document> render(InvoicePrintData data, RenderSpec spec) async {
    final doc = pw.Document();
    final pf = spec.paperFormat;
    final docType = data.isPurchase ? PrintDocumentType.purchaseInvoice : PrintDocumentType.salesInvoice;
    final mode = _layoutEngine.resolveLayoutMode(docType, pf);

    final isRollMedia = pf.continuousRoll;
    final double pageHeightMm = isRollMedia
        ? _layoutEngine.estimateRollContentHeightMm(
            itemCount: data.items.length,
            hasHeader: true,
            hasFooter: true,
            hasNotes: data.notes != null && data.notes!.isNotEmpty,
          )
        : pf.heightMm;

    if (isRollMedia) {
      doc.addPage(
        pw.Page(
          pageFormat: pf.toPdfPageFormat(contentHeightMm: pageHeightMm),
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

  pw.Widget _buildHeader(InvoicePrintData data, RenderSpec spec, {required bool isCompact}) {
    final bold = spec.boldFont;
    final theme = spec.printTheme;
    final showLogo = spec.templateConfig?.showHeaderLogo ?? true;

    final String docTitle = data.isPurchase
        ? 'فاتورة مشتريات'
        : (data.type == 'installment' ? 'فاتورة مبيعات (تقسيط)' : 'فاتورة مبيعات');

    return pw.Column(
      children: [
        ERPPrintComponents.companyHeader(
          settings: spec.appSettings,
          fallbackName: data.companyName,
          boldFont: bold,
          theme: theme,
          logoImage: spec.logoImage,
          showLogo: showLogo,
          isCompact: isCompact,
        ),
        pw.SizedBox(height: 4),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: pw.BoxDecoration(
            color: theme.headerFillColor,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
          ),
          child: pw.Text(
            docTitle,
            style: ERPPrintComponents.boldText(
              bold,
              fontSize: PdfTypography.title,
              color: theme.headerTextColor,
              extraBold: true,
            ),
          ),
        ),
        pw.SizedBox(height: 4),
      ],
    );
  }

  List<pw.Widget> _buildSections(
    InvoicePrintData data,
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

    // Metadata Box
    widgets.add(
      pw.Container(
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: theme.borderColor, width: 0.8),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Column(
          children: [
            ERPPrintComponents.kvRow('رقم الفاتورة:', data.invoiceNumber, bold, theme: theme, isHighlight: true),
            ERPPrintComponents.kvRow('التاريخ:', data.date, bold, theme: theme),
            ERPPrintComponents.kvRow(data.isPurchase ? 'المورد:' : 'العميل:', data.customer, bold, theme: theme),
            if (data.cashierName != null && data.cashierName!.isNotEmpty)
              ERPPrintComponents.kvRow('الموظف:', data.cashierName!, bold, theme: theme),
          ],
        ),
      ),
    );

    widgets.add(pw.SizedBox(height: 6));

    // Items Section
    if (mode == RenderLayoutMode.erpTable && !isRoll) {
      widgets.add(_buildTableItems(data, spec));
    } else {
      widgets.add(
        pw.Text(
          'الأصناف المباعة (${data.items.length}):',
          style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.section, color: theme.primaryColor),
        ),
      );
      widgets.add(pw.SizedBox(height: 3));
      for (final item in data.items) {
        widgets.add(
          ERPPrintComponents.itemCard(
            title: item.product,
            total: item.total,
            metaInfo: '${item.price} × ${item.quantity}',
            serial: item.serial,
            boldFont: bold,
            theme: theme,
          ),
        );
      }
    }

    widgets.add(ERPPrintComponents.dashedDivider(color: theme.borderColor));

    // Subtotal & Discount calculations
    final hasDiscount = _hasDiscount(data.discount);

    if (hasDiscount) {
      widgets.add(ERPPrintComponents.kvRow('المجموع الفرعي:', data.subtotal, bold, theme: theme));
      widgets.add(ERPPrintComponents.kvRow('الخصم:', data.discount, bold, theme: theme));
    }

    // Grand Total Highlight Box
    widgets.add(
      ERPPrintComponents.grandTotalBox(
        label: hasDiscount ? 'الإجمالي النهائي:' : 'المجموع:',
        amount: data.total,
        boldFont: bold,
        theme: theme,
      ),
    );

    widgets.add(ERPPrintComponents.kvRow('المدفوع:', data.paid, bold, theme: theme));
    widgets.add(ERPPrintComponents.kvRow('المتبقي:', data.remaining, bold, theme: theme, isTotal: true));

    if (data.notes != null && data.notes!.isNotEmpty) {
      widgets.add(ERPPrintComponents.dashedDivider(color: theme.borderColor));
      widgets.add(
        pw.Text(
          'ملاحظات: ${data.notes!}',
          style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.small, color: PdfColors.black, extraBold: true),
        ),
      );
    }

    // Optional QR Code Widget
    final showQR = spec.templateConfig?.showQRCode ?? true;
    final qrText = (data.qrData != null && data.qrData!.isNotEmpty)
        ? data.qrData!
        : '${data.companyName} | ${data.invoiceNumber} | ${data.total}';

    if (showQR) {
      widgets.add(pw.SizedBox(height: 6));
      widgets.add(
        pw.Center(
          child: pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: qrText,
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

  bool _hasDiscount(String discount) {
    if (discount.trim().isEmpty) return false;
    final digitsOnly = discount.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return false;
    final value = int.tryParse(digitsOnly) ?? 0;
    return value > 0;
  }

  pw.Widget _buildTableItems(InvoicePrintData data, RenderSpec spec) {
    final bold = spec.boldFont;
    final theme = spec.printTheme;

    final headers = ['#', 'الصنف / الوصف', 'السيريال', 'السعر', 'الكمية', 'الإجمالي'];

    return pw.Table(
      border: pw.TableBorder.all(color: theme.borderColor, width: 0.5),
      columnWidths: const {
        0: pw.FixedColumnWidth(25),
        1: pw.FlexColumnWidth(3),
        2: pw.FlexColumnWidth(2),
        3: pw.FixedColumnWidth(60),
        4: pw.FixedColumnWidth(35),
        5: pw.FixedColumnWidth(65),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: theme.headerFillColor),
          children: headers.map((h) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(5),
              child: pw.Text(
                ERPPrintComponents.clean(h),
                textAlign: pw.TextAlign.center,
                textDirection: pw.TextDirection.rtl,
                style: ERPPrintComponents.boldText(
                  bold,
                  fontSize: PdfTypography.tableHeader,
                  color: theme.headerTextColor,
                  extraBold: true,
                ),
              ),
            );
          }).toList(),
        ),
        ...data.items.asMap().entries.map((entry) {
          final idx = entry.key + 1;
          final item = entry.value;
          final isEven = idx % 2 == 0;

          return pw.TableRow(
            decoration: isEven ? pw.BoxDecoration(color: theme.highlightFillColor) : null,
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  '$idx',
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.item, color: PdfColors.black),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(item.product),
                  textDirection: pw.TextDirection.rtl,
                  style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.item, color: theme.textColor),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(item.serial ?? '-'),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.itemSerial, color: PdfColors.black),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(item.price),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.item, color: PdfColors.black),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  '${item.quantity}',
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.item, color: PdfColors.black),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(item.total),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(bold, fontSize: PdfTypography.item, color: theme.primaryColor, extraBold: true),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}
