// ===========================================================================
// Dynamic CustomerStatementRenderer — Customer & Supplier Statements.
//
// Dynamic rendering engine:
//   • A4 / Sheet → Professional accounting statement with KPI summary cards & ledger tables.
//   • Thermal 80mm / 58mm → Receipt format with stacked transaction cards.
// Full support for all 4 visibility toggles (Header Logo, QR Code, Timestamp, Page Numbers).
// ===========================================================================

import 'package:pdf/widgets.dart' as pw;
import '../engine/dynamic_layout_engine.dart';
import '../print_data_models.dart';
import 'document_renderer.dart';
import 'pdf_widgets.dart';
import 'receipt_metrics.dart';
import 'render_spec.dart';

class CustomerStatementRenderer
    extends DocumentRenderer<CustomerStatementPrintData> {
  const CustomerStatementRenderer({
    DynamicLayoutEngine layoutEngine = const DynamicLayoutEngine(),
  }) : _layoutEngine = layoutEngine;

  final DynamicLayoutEngine _layoutEngine;

  @override
  Future<pw.Document> render(
    CustomerStatementPrintData data,
    RenderSpec spec,
  ) async {
    final doc = pw.Document();
    final pf = spec.paperFormat;
    final mode = _layoutEngine.resolveLayoutMode(
      data.isSupplier
          ? PrintDocumentType.supplierStatement
          : PrintDocumentType.customerStatement,
      pf,
    );

    if (pf.continuousRoll) {
      final contentMm = ReceiptMetrics.statementContentMm(data);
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

  String _docTitle(CustomerStatementPrintData data) {
    return data.isSupplier ? 'كشف حساب مورد' : 'كشف حساب عميل';
  }

  pw.Widget _buildHeader(
    CustomerStatementPrintData data,
    RenderSpec spec, {
    required bool isCompact,
  }) {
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
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: pw.BoxDecoration(
            color: spec.printTheme.headerFillColor,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
          ),
          child: pw.Text(
            _docTitle(data),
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
    CustomerStatementPrintData data,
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

    // Party Information Box
    widgets.add(
      pw.Container(
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: theme.borderColor, width: 0.8),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Column(
          children: [
            ERPPrintComponents.kvRow(
              data.isSupplier ? 'اسم المورد:' : 'اسم العميل:',
              data.customerName,
              bold,
              theme: theme,
              isHighlight: true,
            ),
            if (data.phone.isNotEmpty)
              ERPPrintComponents.kvRow(
                'الهاتف:',
                data.phone,
                bold,
                theme: theme,
              ),
            ERPPrintComponents.kvRow(
              'الفترة من:',
              data.dateFrom ?? '-',
              bold,
              theme: theme,
            ),
            ERPPrintComponents.kvRow(
              'إلى:',
              data.dateTo ?? '-',
              bold,
              theme: theme,
            ),
          ],
        ),
      ),
    );

    widgets.add(pw.SizedBox(height: 6));

    // KPI Summary Metrics Cards
    widgets.add(
      ERPPrintComponents.summaryCardsRow(
        metrics: [
          {'label': 'إجمالي المشتريات/الفواتير', 'value': data.totalPurchases},
          {'label': 'إجمالي المدفوعات', 'value': data.totalPaid},
          {'label': 'الرصيد النهائي المستحق', 'value': data.remaining},
        ],
        boldFont: bold,
        theme: theme,
      ),
    );

    widgets.add(pw.SizedBox(height: 6));

    // Invoice Rows / Transactions
    if (data.invoiceRows.isNotEmpty) {
      if (mode == RenderLayoutMode.erpTable && !isRoll) {
        widgets.add(_buildInvoicesTable(data, spec));
      } else {
        widgets.add(
          pw.Text(
            'سجل الفواتير والمعاملات:',
            style: ERPPrintComponents.boldText(
              bold,
              fontSize: PdfTypography.section,
              color: theme.primaryColor,
            ),
          ),
        );
        widgets.add(pw.SizedBox(height: 3));
        for (final row in data.invoiceRows) {
          widgets.add(
            ERPPrintComponents.itemCard(
              title: 'فاتورة #${row.invoiceNumber}',
              total: row.total,
              metaInfo: 'التاريخ: ${row.date} | المتبقي: ${row.remaining}',
              boldFont: bold,
              theme: theme,
            ),
          );
        }
      }
    }

    widgets.add(pw.SizedBox(height: 6));

    // Payments Section
    if (data.paymentRows.isNotEmpty) {
      if (mode == RenderLayoutMode.erpTable && !isRoll) {
        widgets.add(_buildPaymentsTable(data, spec));
      } else {
        widgets.add(
          pw.Text(
            'سجل الدفعات المقبوضة:',
            style: ERPPrintComponents.boldText(
              bold,
              fontSize: PdfTypography.section,
              color: theme.primaryColor,
            ),
          ),
        );
        widgets.add(pw.SizedBox(height: 3));
        for (final row in data.paymentRows) {
          widgets.add(
            ERPPrintComponents.itemCard(
              title: 'إيصال #${row.receiptNumber}',
              total: row.amount,
              metaInfo: 'التاريخ: ${row.date} | المستلم: ${row.employee}',
              boldFont: bold,
              theme: theme,
            ),
          );
        }
      }
    }

    widgets.add(ERPPrintComponents.dashedDivider(color: theme.borderColor));

    // Grand Total Balance Box
    widgets.add(
      ERPPrintComponents.grandTotalBox(
        label: 'الرصيد النهائي المستحق:',
        amount: data.remaining,
        boldFont: bold,
        theme: theme,
      ),
    );

    // Optional QR Code
    final showQR = spec.templateConfig?.showQRCode ?? true;
    if (showQR) {
      widgets.add(pw.SizedBox(height: 6));
      widgets.add(
        pw.Center(
          child: pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data:
                '${data.companyName} | ${_docTitle(data)} | ${data.customerName} | ${data.remaining}',
            width: isRoll ? 55 : 70,
            height: isRoll ? 55 : 70,
          ),
        ),
      );
    }

    // Signatures block for sheet statements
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
              'توقيع المحاسب: ________________',
              style: ERPPrintComponents.boldText(
                bold,
                fontSize: PdfTypography.small,
                color: theme.textColor,
              ),
            ),
          ],
        ),
      );
    } else {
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

  pw.Widget _buildInvoicesTable(
    CustomerStatementPrintData data,
    RenderSpec spec,
  ) {
    final bold = spec.boldFont;
    final theme = spec.printTheme;
    final headers = [
      '#',
      'رقم الفاتورة',
      'التاريخ',
      'النوع',
      'الإجمالي',
      'المتبقي',
    ];

    return pw.Table(
      border: pw.TableBorder.all(color: theme.borderColor, width: 0.5),
      columnWidths: const {
        0: pw.FixedColumnWidth(25),
        1: pw.FlexColumnWidth(2),
        2: pw.FlexColumnWidth(2),
        3: pw.FixedColumnWidth(55),
        4: pw.FixedColumnWidth(60),
        5: pw.FixedColumnWidth(60),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: theme.headerFillColor),
          children: headers
              .map(
                (h) => pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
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
                ),
              )
              .toList(),
        ),
        ...data.invoiceRows.asMap().entries.map((entry) {
          final idx = entry.key + 1;
          final row = entry.value;
          return pw.TableRow(
            decoration: idx % 2 == 0
                ? pw.BoxDecoration(color: theme.highlightFillColor)
                : null,
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  '$idx',
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(row.invoiceNumber),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(row.date),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(row.type),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(row.total),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(row.remaining),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                    color: theme.primaryColor,
                    extraBold: true,
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _buildPaymentsTable(
    CustomerStatementPrintData data,
    RenderSpec spec,
  ) {
    final bold = spec.boldFont;
    final theme = spec.printTheme;
    final headers = ['#', 'رقم الإيصال', 'التاريخ', 'المبلغ', 'المستلم'];

    return pw.Table(
      border: pw.TableBorder.all(color: theme.borderColor, width: 0.5),
      columnWidths: const {
        0: pw.FixedColumnWidth(25),
        1: pw.FlexColumnWidth(2),
        2: pw.FlexColumnWidth(2),
        3: pw.FixedColumnWidth(65),
        4: pw.FlexColumnWidth(2),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: theme.headerFillColor),
          children: headers
              .map(
                (h) => pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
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
                ),
              )
              .toList(),
        ),
        ...data.paymentRows.asMap().entries.map((entry) {
          final idx = entry.key + 1;
          final row = entry.value;
          return pw.TableRow(
            decoration: idx % 2 == 0
                ? pw.BoxDecoration(color: theme.highlightFillColor)
                : null,
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  '$idx',
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(row.receiptNumber),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(row.date),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(row.amount),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                    color: theme.primaryColor,
                    extraBold: true,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  ERPPrintComponents.clean(row.employee),
                  textAlign: pw.TextAlign.center,
                  style: ERPPrintComponents.boldText(
                    bold,
                    fontSize: PdfTypography.small,
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}
