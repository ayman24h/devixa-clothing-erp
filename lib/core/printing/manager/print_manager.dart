// ===========================================================================
// PrintManager — Single façade for ERP Printing and Preview.
//
// Features:
//   1. Supports Direct Printing vs Live WYSIWYG Preview Workflow.
//   2. Respects user PrintPreferencesService workflow mode (Direct, Preview, Ask).
//   3. Decoupled layout rendering using `TemplateEngine` and `RenderSpec`.
// ===========================================================================

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../features/settings/domain/entities/settings_entities.dart';
import '../data/print_assignments_repository.dart';
import '../data/print_preferences_service.dart';
import '../engine/pdf_generator.dart';
import '../engine/template_engine.dart';
import '../model/document_type_token.dart';
import '../model/edge_insets_mm.dart';
import '../model/paper_format.dart';
import '../model/paper_formats_catalog.dart';
import '../model/print_assignment.dart';
import '../model/print_template_config.dart';
import '../model/printer_capabilities.dart';
import '../model/printer_profile.dart';
import '../presentation/widgets/print_action_dialog.dart';
import '../presentation/widgets/print_preview_dialog.dart';
import '../print_data_models.dart';
import '../printer/print_types.dart';
import '../printer/printer_adapter.dart';
import '../render/pdf_font_provider.dart';
import '../render/render_spec.dart';
import 'printer_resolver.dart';
import 'template_resolver.dart';

class PrintManager {
  PrintManager({
    required PrintAssignmentsRepository assignments,
    required TemplateResolver templateResolver,
    required PrinterResolver printerResolver,
    PdfFontProvider? fonts,
    TemplateEngine engine = const TemplateEngine(),
    PdfGenerator generator = const PdfGenerator(),
    PrinterAdapter? adapter,
    Logger? logger,
  })  : _assignments = assignments,
        _templateResolver = templateResolver,
        _printerResolver = printerResolver,
        _fonts = fonts ?? PdfFontProvider(),
        _engine = engine,
        _generator = generator,
        _adapter = adapter,
        _log = logger;

  final PrintAssignmentsRepository _assignments;
  final TemplateResolver _templateResolver;
  final PrinterResolver _printerResolver;
  final PdfFontProvider _fonts;
  final TemplateEngine _engine;
  final PdfGenerator _generator;
  final PrinterAdapter? _adapter;
  final Logger? _log;

  // ---- Public Preview API (Unified Print Preview Dialog) --------------------

  /// Opens the live WYSIWYG PrintPreviewDialog for any printable document.
  Future<PrintResult?> previewDocument(
    BuildContext context, {
    required PrintDocumentType type,
    required dynamic data,
    AppSettingsEntity? appSettings,
    PaperFormat? paperFormat,
  }) async {
    return PrintPreviewDialog.show(
      context,
      docType: type,
      docData: data,
      initialPaperFormat: paperFormat,
      appSettings: appSettings,
      adapter: _adapter,
      pdfFontProvider: _fonts,
    );
  }

  Future<PrintActionChoice?> _resolveWorkflow(BuildContext context) async {
    final mode = await PrintPreferencesService.loadWorkflowMode();
    switch (mode) {
      case PrintWorkflowMode.direct:
        return PrintActionChoice.direct;
      case PrintWorkflowMode.preview:
        return PrintActionChoice.preview;
      case PrintWorkflowMode.ask:
        return PrintActionDialog.show(context);
    }
  }

  // ---- Typed Document Printing Helper Methods -----------------------------

  Future<PrintResult> printInvoice(
    InvoicePrintData data, {
    BuildContext? context,
    AppSettingsEntity? appSettings,
    int? profileId,
    int? templateId,
    PrintDestination destination = PrintDestination.directPrint,
  }) async {
    if (context != null) {
      final choice = await _resolveWorkflow(context);
      if (choice == null) return const PrintResult.failure('تم إلغاء الطباعة');
      if (choice == PrintActionChoice.preview) {
        final res = await previewDocument(
          context,
          type: data.isPurchase ? PrintDocumentType.purchaseInvoice : PrintDocumentType.salesInvoice,
          data: data,
          appSettings: appSettings,
        );
        return res ?? const PrintResult.failure('تم إلغاء الطباعة');
      }
    }

    return _run(
      type: data.isPurchase ? PrintDocumentType.purchaseInvoice : PrintDocumentType.salesInvoice,
      supports: (c) => c.invoiceSupported || c.receiptSupported,
      fallbackPaper: PaperFormatsCatalog.receipt80,
      overrideProfileId: profileId,
      overrideTemplateId: templateId,
      jobName: 'Invoice ${data.invoiceNumber}',
      destination: destination,
      appSettings: appSettings,
      render: (spec) => _engine.invoice(data, spec),
    );
  }

  Future<PrintResult> printInstallmentReceipt(
    InstallmentReceiptPrintData data, {
    BuildContext? context,
    AppSettingsEntity? appSettings,
    int? profileId,
    int? templateId,
    PrintDestination destination = PrintDestination.directPrint,
  }) async {
    if (context != null) {
      final choice = await _resolveWorkflow(context);
      if (choice == null) return const PrintResult.failure('تم إلغاء الطباعة');
      if (choice == PrintActionChoice.preview) {
        final res = await previewDocument(
          context,
          type: data.isVoucher ? PrintDocumentType.paymentVoucher : PrintDocumentType.installmentReceipt,
          data: data,
          appSettings: appSettings,
        );
        return res ?? const PrintResult.failure('تم إلغاء الطباعة');
      }
    }

    return _run(
      type: PrintDocumentType.installmentReceipt,
      supports: (c) => c.receiptSupported || c.invoiceSupported,
      fallbackPaper: PaperFormatsCatalog.receipt80,
      overrideProfileId: profileId,
      overrideTemplateId: templateId,
      jobName: 'Receipt ${data.receiptNumber}',
      destination: destination,
      appSettings: appSettings,
      render: (spec) => _engine.installmentReceipt(data, spec),
    );
  }

  Future<PrintResult> printStatement(
    CustomerStatementPrintData data, {
    BuildContext? context,
    AppSettingsEntity? appSettings,
    int? profileId,
    int? templateId,
    PrintDestination destination = PrintDestination.directPrint,
  }) async {
    if (context != null) {
      final choice = await _resolveWorkflow(context);
      if (choice == null) return const PrintResult.failure('تم إلغاء الطباعة');
      if (choice == PrintActionChoice.preview) {
        final res = await previewDocument(
          context,
          type: data.isSupplier ? PrintDocumentType.supplierStatement : PrintDocumentType.customerStatement,
          data: data,
          appSettings: appSettings,
        );
        return res ?? const PrintResult.failure('تم إلغاء الطباعة');
      }
    }

    return _run(
      type: data.isSupplier ? PrintDocumentType.supplierStatement : PrintDocumentType.customerStatement,
      supports: (c) => c.statementSupported || c.invoiceSupported,
      fallbackPaper: PaperFormatsCatalog.receipt80,
      overrideProfileId: profileId,
      overrideTemplateId: templateId,
      jobName: 'Statement ${data.customerCode}',
      destination: destination,
      appSettings: appSettings,
      render: (spec) => _engine.statement(data, spec),
    );
  }

  Future<PrintResult> printLabels(
    List<BarcodeLabelData> labels, {
    BuildContext? context,
    AppSettingsEntity? appSettings,
    int? profileId,
    int? templateId,
    PrintDestination destination = PrintDestination.directPrint,
  }) async {
    if (labels.isEmpty) {
      return const PrintResult.failure('لا توجد ملصقات للطباعة');
    }

    if (context != null) {
      final choice = await _resolveWorkflow(context);
      if (choice == null) return const PrintResult.failure('تم إلغاء الطباعة');
      if (choice == PrintActionChoice.preview) {
        final res = await previewDocument(
          context,
          type: PrintDocumentType.barcodeLabel,
          data: labels,
          appSettings: appSettings,
          paperFormat: PaperFormatsCatalog.label50x40,
        );
        return res ?? const PrintResult.failure('تم إلغاء الطباعة');
      }
    }

    return _run(
      type: PrintDocumentType.barcodeLabel,
      supports: (c) => c.barcodeSupported,
      fallbackPaper: PaperFormatsCatalog.label50x40,
      overrideProfileId: profileId,
      overrideTemplateId: templateId,
      jobName: 'Labels',
      destination: destination,
      appSettings: appSettings,
      render: (spec) => _engine.labels(labels, spec),
    );
  }

  Future<PrintResult> printReport(
    ERPReportPrintData data, {
    BuildContext? context,
    AppSettingsEntity? appSettings,
    int? profileId,
    int? templateId,
    PrintDestination destination = PrintDestination.directPrint,
  }) async {
    if (context != null) {
      final choice = await _resolveWorkflow(context);
      if (choice == null) return const PrintResult.failure('تم إلغاء الطباعة');
      if (choice == PrintActionChoice.preview) {
        final res = await previewDocument(
          context,
          type: PrintDocumentType.genericReport,
          data: data,
          appSettings: appSettings,
          paperFormat: PaperFormatsCatalog.a4Landscape,
        );
        return res ?? const PrintResult.failure('تم إلغاء الطباعة');
      }
    }

    return _run(
      type: PrintDocumentType.genericReport,
      supports: (c) => c.invoiceSupported,
      fallbackPaper: PaperFormatsCatalog.a4Landscape,
      overrideProfileId: profileId,
      overrideTemplateId: templateId,
      jobName: 'Report ${data.title}',
      destination: destination,
      appSettings: appSettings,
      render: (spec) => _engine.report(data, spec),
    );
  }

  Future<List<PrinterInfo>> listPrinters() async {
    final adapter = _requireAdapter();
    return adapter.listPrinters();
  }

  // ---- Internals -----------------------------------------------------------

  Future<PrintResult> _run({
    required PrintDocumentType type,
    required bool Function(PrinterCapabilities) supports,
    required PaperFormat fallbackPaper,
    required Future<pw.Document> Function(RenderSpec spec) render,
    required String jobName,
    required PrintDestination destination,
    AppSettingsEntity? appSettings,
    int? overrideProfileId,
    int? overrideTemplateId,
  }) async {
    final token = type.dbToken;
    try {
      final assignment = (await _assignments.forDocumentType(token)).dataOrNull;

      final PrintTemplateConfig fallbackTemplate = PrintTemplateConfig(
        name: 'fallback',
        documentType: token,
        paperFormat: fallbackPaper,
      );
      final template = await _templateResolver.resolve(
        documentType: token,
        assignedTemplateId: overrideTemplateId ?? assignment?.printTemplateId,
        fallback: fallbackTemplate,
      );

      final profile = await _printerResolver.resolve(
        assignedProfileId: overrideProfileId ?? assignment?.printerProfileId,
        supports: supports,
        fallbackPaper: template.paperFormat,
      );

      final int copies = _effectiveCopies(assignment, profile);
      final PrinterProfile effProfile = profile.copyWith(copies: copies);
      final PaperFormat paper = _effectiveFormat(template, effProfile);

      final spec = await RenderSpec.create(paper, _fonts, config: template, appSettings: appSettings);
      final doc = await render(spec);
      final Uint8List bytes = await _generator.toBytes(doc);

      _log?.i(
        'Print[$token] → template="${template.name}" '
        'printer="${effProfile.printerName.isEmpty ? '(OS default)' : effProfile.printerName}" '
        'paper=${paper.id} copies=${effProfile.copies} dest=$destination',
      );

      return _dispatch(effProfile, paper, bytes, jobName, destination);
    } catch (e, st) {
      _log?.e('Print failed for $token', error: e, stackTrace: st);
      return PrintResult.failure('فشل تجهيز أمر الطباعة: $e');
    }
  }

  int _effectiveCopies(PrintAssignment? assignment, PrinterProfile profile) {
    final int c = assignment?.copies ?? profile.copies;
    return c < 1 ? 1 : c;
  }

  PaperFormat _effectiveFormat(PrintTemplateConfig t, PrinterProfile p) {
    final EdgeInsetsMm combined = EdgeInsetsMm(
      left: t.paperFormat.margins.left + p.printableArea.left + p.margins.left,
      top: t.paperFormat.margins.top + p.printableArea.top + p.margins.top,
      right: t.paperFormat.margins.right + p.printableArea.right + p.margins.right,
      bottom: t.paperFormat.margins.bottom + p.printableArea.bottom + p.margins.bottom,
    );
    return t.paperFormat.copyWith(
      margins: combined,
      orientation: p.orientation,
    );
  }

  Future<PrintResult> _dispatch(
    PrinterProfile profile,
    PaperFormat paper,
    Uint8List bytes,
    String name,
    PrintDestination destination,
  ) async {
    final adapter = _requireAdapter();
    final format = paper.toPdfPageFormat();
    switch (destination) {
      case PrintDestination.directPrint:
        return adapter.printPdf(
          bytes: bytes,
          profile: profile,
          format: format,
          name: name,
        );
      case PrintDestination.preview:
        return adapter.previewPdf(bytes: bytes, format: format, name: name);
      case PrintDestination.share:
        return adapter.sharePdf(bytes: bytes, fileName: '$name.pdf');
    }
  }

  PrinterAdapter _requireAdapter() {
    final adapter = _adapter;
    if (adapter == null) {
      throw StateError(
        'PrintManager was constructed without a PrinterAdapter. Provide `adapter:` in DI.',
      );
    }
    return adapter;
  }
}
