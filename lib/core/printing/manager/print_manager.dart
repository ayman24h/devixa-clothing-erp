// ===========================================================================
// PrintManager — the single façade the presentation layer uses to print.
//
// Final flow enforced by this class:
//
//   Screen → PrintManager → PrintAssignment → Template + Printer resolution
//          → RenderSpec → TemplateEngine (render) → PdfGenerator (bytes)
//          → PrinterAdapter → physical printer
//
// Responsibilities:
//   1. Load the PrintAssignment for a document type (DocumentType → Template +
//      Printer). Falls back gracefully when nothing is configured.
//   2. Resolve the PrintTemplateConfig (TemplateResolver) and PrinterProfile
//      (PrinterResolver, routed by CAPABILITY — never by printer brand).
//   3. Combine template geometry with the printer's printable area/margins to
//      build the effective RenderSpec.
//   4. Ask the TemplateEngine to render and the PdfGenerator to serialize.
//   5. Dispatch to the PrinterAdapter for the chosen destination.
//
// The manager never touches the printing package or PDF widgets directly, and
// screens never touch printers, PDFs, templates, or assignments directly.
// ===========================================================================

import 'dart:typed_data';

import 'package:logger/logger.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/print_assignments_repository.dart';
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

  // ---- Public API ----------------------------------------------------------

  Future<PrintResult> printInvoice(
    InvoicePrintData data, {
    int? profileId,
    int? templateId,
    PrintDestination destination = PrintDestination.directPrint,
  }) {
    return _run(
      type: PrintDocumentType.salesInvoice,
      supports: (c) => c.invoiceSupported || c.receiptSupported,
      fallbackPaper: PaperFormatsCatalog.receipt80,
      overrideProfileId: profileId,
      overrideTemplateId: templateId,
      jobName: 'Invoice ${data.invoiceNumber}',
      destination: destination,
      render: (spec) => _engine.invoice(data, spec),
    );
  }

  Future<PrintResult> printInstallmentReceipt(
    InstallmentReceiptPrintData data, {
    int? profileId,
    int? templateId,
    PrintDestination destination = PrintDestination.directPrint,
  }) {
    return _run(
      type: PrintDocumentType.installmentReceipt,
      supports: (c) => c.receiptSupported || c.invoiceSupported,
      fallbackPaper: PaperFormatsCatalog.receipt80,
      overrideProfileId: profileId,
      overrideTemplateId: templateId,
      jobName: 'Receipt ${data.receiptNumber}',
      destination: destination,
      render: (spec) => _engine.installmentReceipt(data, spec),
    );
  }

  Future<PrintResult> printStatement(
    CustomerStatementPrintData data, {
    int? profileId,
    int? templateId,
    PrintDestination destination = PrintDestination.directPrint,
  }) {
    return _run(
      type: PrintDocumentType.customerStatement,
      supports: (c) => c.statementSupported || c.invoiceSupported,
      fallbackPaper: PaperFormatsCatalog.receipt80,
      overrideProfileId: profileId,
      overrideTemplateId: templateId,
      jobName: 'Statement ${data.customerCode}',
      destination: destination,
      render: (spec) => _engine.statement(data, spec),
    );
  }

  Future<PrintResult> printLabels(
    List<BarcodeLabelData> labels, {
    int? profileId,
    int? templateId,
    PrintDestination destination = PrintDestination.directPrint,
  }) {
    if (labels.isEmpty) {
      return Future.value(
        const PrintResult.failure('لا توجد ملصقات للطباعة'),
      );
    }
    return _run(
      type: PrintDocumentType.barcodeLabel,
      supports: (c) => c.barcodeSupported,
      fallbackPaper: PaperFormatsCatalog.label50x40,
      overrideProfileId: profileId,
      overrideTemplateId: templateId,
      jobName: 'Labels',
      destination: destination,
      render: (spec) => _engine.labels(labels, spec),
    );
  }

  /// Expose printer discovery to Settings / test utilities.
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
    int? overrideProfileId,
    int? overrideTemplateId,
  }) async {
    final token = type.dbToken;
    try {
      // 1) Assignment (DocumentType → Template + Printer).
      final assignment =
          (await _assignments.forDocumentType(token)).dataOrNull;

      // 2) Template resolution.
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

      // 3) Printer resolution (by capability).
      final profile = await _printerResolver.resolve(
        assignedProfileId: overrideProfileId ?? assignment?.printerProfileId,
        supports: supports,
        fallbackPaper: template.paperFormat,
      );

      // 4) Effective geometry + copies.
      final int copies = _effectiveCopies(assignment, profile);
      final PrinterProfile effProfile = profile.copyWith(copies: copies);
      final PaperFormat paper = _effectiveFormat(template, effProfile);

      // 5) Render → bytes.
      final spec = await RenderSpec.create(paper, _fonts);
      final doc = await render(spec);
      final Uint8List bytes = await _generator.toBytes(doc);

      _log?.i(
        'Print[$token] → template="${template.name}" '
        'printer="${effProfile.printerName.isEmpty ? '(OS default)' : effProfile.printerName}" '
        'paper=${paper.id} copies=${effProfile.copies} dest=$destination',
      );

      // 6) Dispatch.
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

  /// Combine the template's page geometry with the printer's printable area
  /// and user margins (and the printer's orientation). For a freshly-created
  /// default profile (zero printable area / margins) the effective format
  /// equals the template's own format, preserving current output.
  PaperFormat _effectiveFormat(PrintTemplateConfig t, PrinterProfile p) {
    final EdgeInsetsMm combined = EdgeInsetsMm(
      left: t.paperFormat.margins.left + p.printableArea.left + p.margins.left,
      top: t.paperFormat.margins.top + p.printableArea.top + p.margins.top,
      right:
          t.paperFormat.margins.right + p.printableArea.right + p.margins.right,
      bottom: t.paperFormat.margins.bottom +
          p.printableArea.bottom +
          p.margins.bottom,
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
        'PrintManager was constructed without a PrinterAdapter. '
        'Provide `adapter:` in DI to enable direct printing/preview.',
      );
    }
    return adapter;
  }
}
