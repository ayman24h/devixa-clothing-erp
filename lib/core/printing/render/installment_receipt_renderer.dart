// ===========================================================================
// Dynamic InstallmentReceiptRenderer — Receipts across Sheet & Thermal.
//
// Handles Installment Receipts, Cash Receipts, Payment Vouchers, etc.
// Features:
//   • Full support for visibility toggles (Header Logo, QR Code, Timestamp, Page Numbers).
//   • Dynamic Footer strictly at the bottom.
// ===========================================================================
import 'package:pdf/widgets.dart' as pw;
import '../engine/dynamic_layout_engine.dart';
import '../print_data_models.dart';
import 'document_renderer.dart';
import 'pdf_widgets.dart';
import 'receipt_metrics.dart';
import 'render_spec.dart';

class InstallmentReceiptRenderer
    extends DocumentRenderer<InstallmentReceiptPrintData> {
  const InstallmentReceiptRenderer({
    DynamicLayoutEngine layoutEngine = const DynamicLayoutEngine(),
  }) : _layoutEngine = layoutEngine;

  final DynamicLayoutEngine _layoutEngine;

  @override
  Future<pw.Document> render(
    InstallmentReceiptPrintData data,
    RenderSpec spec,
  ) async {
    final doc = pw.Document();
    final pf = spec.paperFormat;
    final mode = _layoutEngine.resolveLayoutMode(
      PrintDocumentType.installmentReceipt,
      pf,
    );

    final isRollMedia = pf.continuousRoll;

    if (isRollMedia) {
      final contentMm = ReceiptMetrics.installmentReceiptContentMm(data);
      doc.addPage(
        pw.Page(
          pageFormat: pf.toPdfPageFormat(
            contentHeightMm: contentMm + pf.margins.vertical + 40.0,
          ),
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

  pw.Widget _buildHeader(
    InstallmentReceiptPrintData data,
    RenderSpec spec, {
    required bool isCompact,
  }) {
    final String receiptTitle = data.isVoucher
        ? 'سند ${data.voucherType}'
        : 'إيصال استلام نقدية';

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
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          decoration: pw.BoxDecoration(
            color: spec.printTheme.headerFillColor,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
          ),
          child: pw.Text(
            receiptTitle,
            style: ERPPrintComponents.boldText(
              spec.boldFont,
              fontSize: PdfTypography.title,
              color: spec.printTheme.headerTextColor,
              extraBold: true,
            ),
          ),
        ),
        pw.SizedBox(height: 4),
      ],
    );
  }

  List<pw.Widget> _buildSections(
    InstallmentReceiptPrintData data,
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

    // Metadata Container
    widgets.add(
      pw.Container(
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          color: theme.highlightFillColor,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
          border: pw.Border.all(color: theme.borderColor, width: 0.5),
        ),
        child: pw.Column(
          children: [
            ERPPrintComponents.kvRow(
              'رقم الإيصال:',
              data.receiptNumber,
              bold,
              theme: theme,
            ),
            ERPPrintComponents.kvRow('التاريخ:', data.date, bold, theme: theme),
            ERPPrintComponents.kvRow(
              'اسم الطرف:',
              data.customer,
              bold,
              theme: theme,
            ),
            if (data.contract.isNotEmpty && data.contract != '-')
              ERPPrintComponents.kvRow(
                'العقد / المرجع:',
                data.contract,
                bold,
                theme: theme,
              ),
            ERPPrintComponents.kvRow(
              'طريقة الدفع:',
              data.paymentMethod,
              bold,
              theme: theme,
            ),
            if (data.cashierName != null && data.cashierName!.isNotEmpty)
              ERPPrintComponents.kvRow(
                'الموظف المستلم:',
                data.cashierName!,
                bold,
                theme: theme,
              ),
          ],
        ),
      ),
    );

    widgets.add(pw.SizedBox(height: 6));

    // Amount Paid Highlight Box
    widgets.add(
      ERPPrintComponents.grandTotalBox(
        label: 'المبلغ المدفوع:',
        amount: data.amount,
        boldFont: bold,
        theme: theme,
      ),
    );

    if (data.remainingBalance != null &&
        data.remainingBalance!.isNotEmpty &&
        data.remainingBalance != '0.00 ج.م' &&
        data.remainingBalance != '0 ج.م') {
      widgets.add(
        ERPPrintComponents.kvRow(
          'الرصيد المتبقي بالعقد:',
          data.remainingBalance!,
          bold,
          theme: theme,
          isTotal: true,
        ),
      );
    }

    if (data.notes != null && data.notes!.isNotEmpty) {
      widgets.add(ERPPrintComponents.dashedDivider(color: theme.borderColor));
      widgets.add(
        pw.Text(
          'ملاحظات: ${data.notes!}',
          style: ERPPrintComponents.boldText(
            bold,
            fontSize: PdfTypography.small,
            color: theme.textColor,
          ),
        ),
      );
    }

    // Optional Barcode / QR Code
    final showQR = spec.templateConfig?.showQRCode ?? true;
    final qrText = (data.qrData != null && data.qrData!.isNotEmpty)
        ? data.qrData!
        : '${data.companyName} | ${data.receiptNumber} | ${data.amount}';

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

    // Signatures / Footer
    if (!isRoll) {
      widgets.add(pw.SizedBox(height: 25));
      widgets.add(
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'توقيع المستلم: ________________',
              style: ERPPrintComponents.boldText(
                bold,
                fontSize: PdfTypography.small,
                color: theme.textColor,
              ),
            ),
            pw.Text(
              'توقيع الموظف: ________________',
              style: ERPPrintComponents.boldText(
                bold,
                fontSize: PdfTypography.small,
                color: theme.textColor,
              ),
            ),
          ],
        ),
      );
    }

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

    return widgets;
  }
}
