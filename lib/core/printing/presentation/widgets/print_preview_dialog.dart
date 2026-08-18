// ===========================================================================
// PrintPreviewDialog — Unified Interactive WYSIWYG Live ERP Print Engine UI.
//
// Enforces:
//   1. MANDATORY preview before printing for ALL document types.
//   2. Live WYSIWYG re-rendering on any parameter change (no refresh button).
//   3. Responsive sidebar UI preventing all overflow banners.
//   4. Controls for Paper, Printer, Copies, Orientation, Margins, Preset, Theme,
//      Visibility flags, Typography scale, PDF Export, Default Preferences,
//      and Template Management.
//   5. Guarantees PDF bytes are written to file on PDF Export.
// ===========================================================================

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../features/settings/domain/entities/settings_entities.dart';
import '../../data/print_preferences_service.dart';
import '../../engine/pdf_generator.dart';
import '../../engine/template_engine.dart';
import '../../model/edge_insets_mm.dart';
import '../../model/erp_print_theme.dart';
import '../../model/paper_format.dart';
import '../../model/paper_formats_catalog.dart';
import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart' hide PrinterProfile;
import '../../model/print_orientation.dart';
import '../../model/print_template_config.dart';
import '../../model/print_template_preset.dart';
import '../../model/printer_profile.dart';
import '../../print_data_models.dart';
import '../../printer/print_types.dart';
import '../../printer/printer_adapter.dart';
import '../../render/pdf_font_provider.dart';
import '../../render/render_spec.dart';
import 'template_manager_dialog.dart';

class PrintPreviewDialog extends StatefulWidget {
  const PrintPreviewDialog({
    super.key,
    required this.docType,
    required this.docData,
    this.initialPaperFormat,
    this.initialTemplateConfig,
    this.appSettings,
    this.adapter,
    this.pdfFontProvider,
    this.templateEngine = const TemplateEngine(),
    this.pdfGenerator = const PdfGenerator(),
  });

  final PrintDocumentType docType;
  final dynamic docData;
  final PaperFormat? initialPaperFormat;
  final PrintTemplateConfig? initialTemplateConfig;
  final AppSettingsEntity? appSettings;
  final PrinterAdapter? adapter;
  final PdfFontProvider? pdfFontProvider;
  final TemplateEngine templateEngine;
  final PdfGenerator pdfGenerator;

  static Future<PrintResult?> show(
    BuildContext context, {
    required PrintDocumentType docType,
    required dynamic docData,
    PaperFormat? initialPaperFormat,
    PrintTemplateConfig? initialTemplateConfig,
    AppSettingsEntity? appSettings,
    PrinterAdapter? adapter,
    PdfFontProvider? pdfFontProvider,
  }) async {
    return showDialog<PrintResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog.fullscreen(
        child: PrintPreviewDialog(
          docType: docType,
          docData: docData,
          initialPaperFormat: initialPaperFormat,
          initialTemplateConfig: initialTemplateConfig,
          appSettings: appSettings,
          adapter: adapter,
          pdfFontProvider: pdfFontProvider,
        ),
      ),
    );
  }

  @override
  State<PrintPreviewDialog> createState() => _PrintPreviewDialogState();
}

class _PrintPreviewDialogState extends State<PrintPreviewDialog> {
  late PaperFormat _selectedPaper;
  late PrintOrientation _selectedOrientation;
  late PrintTemplateConfig _currentConfig;
  late int _copies;
  late double _marginMm;
  late PdfFontProvider _fontProvider;
  pw.MemoryImage? _logoImage;
  PrinterInfo? _selectedPrinter;
  List<PrinterInfo> _availablePrinters = [];
  bool _isPrinting = false;
  final List<PrintTemplateConfig> _savedTemplates = [];

  @override
  void initState() {
    super.initState();
    _fontProvider = widget.pdfFontProvider ?? PdfFontProvider();
    _selectedPaper = widget.initialPaperFormat ?? PaperFormatsCatalog.receipt80;
    _selectedOrientation = _selectedPaper.orientation;

    _currentConfig = widget.initialTemplateConfig ??
        PrintTemplateConfig(
          name: 'افتراضي ERP',
          documentType: widget.docType.name,
          paperFormat: _selectedPaper,
          presetId: PrintTemplatePreset.thermalPOS.id,
          themeId: ERPPrintTheme.thermalPOS.id,
        );

    _copies = 1;
    _marginMm = _selectedPaper.margins.left;
    _loadCompanyLogo();
    _loadDefaultPreferences();
    _loadPrinters();
  }

  Future<void> _loadCompanyLogo() async {
    String? logoPath = widget.appSettings?.logo;
    if (logoPath == null || logoPath.trim().isEmpty) {
      try {
        final db = sl<AppDatabase>();
        final setting = await db.settingsDao.getSettings();
        logoPath = setting?.logo;
      } catch (_) {}
    }
    if (logoPath != null && logoPath.trim().isNotEmpty) {
      try {
        final pathStr = logoPath.trim();
        if (pathStr.startsWith('data:image')) {
          final base64Data = pathStr.split(',').last;
          final bytes = base64Decode(base64Data);
          if (mounted) {
            setState(() {
              _logoImage = pw.MemoryImage(bytes);
            });
          }
        } else if (!kIsWeb) {
          final file = File(pathStr);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            if (mounted) {
              setState(() {
                _logoImage = pw.MemoryImage(bytes);
              });
            }
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _loadDefaultPreferences() async {
    try {
      final savedPaper = await PrintPreferencesService.loadPaperFormat();
      final savedOrientation = await PrintPreferencesService.loadOrientation();
      final savedCopies = await PrintPreferencesService.loadCopies();
      final savedMargin = await PrintPreferencesService.loadMarginMm();
      final savedConfig = await PrintPreferencesService.loadTemplateConfig(widget.docType.name);

      if (mounted) {
        setState(() {
          if (widget.initialPaperFormat == null) _selectedPaper = savedPaper;
          _selectedOrientation = savedOrientation;
          _copies = savedCopies;
          _marginMm = savedMargin;
          if (widget.initialTemplateConfig == null) _currentConfig = savedConfig;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadPrinters() async {
    if (widget.adapter != null) {
      try {
        final printers = await widget.adapter!.listPrinters();
        if (mounted) {
          setState(() {
            _availablePrinters = printers;
            if (printers.isNotEmpty) _selectedPrinter = printers.first;
          });
        }
      } catch (_) {}
    }
  }

  Future<Uint8List> _buildPdfBytes(PdfPageFormat format) async {
    final effectivePaper = _selectedPaper.copyWith(
      orientation: _selectedOrientation,
      margins: EdgeInsetsMm(left: _marginMm, top: _marginMm, right: _marginMm, bottom: _marginMm),
    );

    final spec = await RenderSpec.create(
      effectivePaper,
      _fontProvider,
      config: _currentConfig,
      appSettings: widget.appSettings,
      logoImage: _logoImage,
    );

    final pw.Document doc;
    switch (widget.docType) {
      case PrintDocumentType.salesInvoice:
      case PrintDocumentType.purchaseInvoice:
        doc = await widget.templateEngine.invoice(widget.docData as InvoicePrintData, spec);
        break;
      case PrintDocumentType.installmentReceipt:
      case PrintDocumentType.cashReceipt:
      case PrintDocumentType.paymentReceipt:
      case PrintDocumentType.paymentVoucher:
        doc = await widget.templateEngine.installmentReceipt(widget.docData as InstallmentReceiptPrintData, spec);
        break;
      case PrintDocumentType.customerStatement:
      case PrintDocumentType.supplierStatement:
        doc = await widget.templateEngine.statement(widget.docData as CustomerStatementPrintData, spec);
        break;
      case PrintDocumentType.barcodeLabel:
        doc = await widget.templateEngine.labels(widget.docData as List<BarcodeLabelData>, spec);
        break;
      case PrintDocumentType.inventoryReport:
      case PrintDocumentType.financialReport:
      case PrintDocumentType.genericReport:
        doc = await widget.templateEngine.report(widget.docData as ERPReportPrintData, spec);
        break;
    }

    return widget.pdfGenerator.toBytes(doc);
  }

  void _onPresetChanged(PrintTemplatePreset? preset) {
    if (preset == null) return;
    setState(() {
      _currentConfig = _currentConfig.copyWith(
        presetId: preset.id,
        themeId: preset.theme.id,
        showHeaderLogo: preset.showHeaderLogo,
        showCompanyInfo: preset.showCompanyInfo,
        showTaxInfo: preset.showTaxInfo,
        showFooterMessage: preset.showFooterMessage,
        showPrintTimestamp: preset.showPrintTimestamp,
        showPageNumbers: preset.showPageNumbers,
        showQRCode: preset.showQRCode,
      );
      _selectedPaper = preset.defaultPaper;
      _marginMm = preset.defaultMarginMm;
    });
  }

  void _onThemeChanged(ERPPrintTheme? theme) {
    if (theme == null) return;
    setState(() {
      _currentConfig = _currentConfig.copyWith(themeId: theme.id);
    });
  }

  void _onPaperChanged(PaperFormat? paper) {
    if (paper == null) return;
    setState(() {
      _selectedPaper = paper;
    });
  }

  Future<void> _saveAsDefaults() async {
    await PrintPreferencesService.saveDefaults(
      paperFormat: _selectedPaper,
      orientation: _selectedOrientation,
      copies: _copies,
      marginMm: _marginMm,
      config: _currentConfig,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم حفظ الإعدادات المفضلة بنجاح! سيتم اعتمادها تلقائياً لكل المستندات.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _exportPdf() async {
    final pdfBytes = await _buildPdfBytes(_selectedPaper.toPdfPageFormat());
    if (kIsWeb) {
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'ERP_Document_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تنزيل ملف PDF بنجاح')),
      );
    } else {
      final result = await FilePicker.saveFile(
        dialogTitle: 'حفظ ملف PDF',
        fileName: 'ERP_Document_${DateTime.now().millisecondsSinceEpoch}.pdf',
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        final file = File(result);
        await file.writeAsBytes(pdfBytes);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم حفظ ملف PDF بنجاح: $result')),
        );
      }
    }
  }

  Future<void> _doPrint() async {
    setState(() => _isPrinting = true);
    try {
      final bytes = await _buildPdfBytes(_selectedPaper.toPdfPageFormat());
      final adapter = widget.adapter;

      if (adapter != null) {
        final profile = PrinterProfile(
          id: 1,
          name: 'DirectPrinter',
          printerName: _selectedPrinter?.name ?? '',
          paperFormat: _selectedPaper,
          copies: _copies,
        );
        final res = await adapter.printPdf(
          bytes: bytes,
          profile: profile,
          format: _selectedPaper.toPdfPageFormat(),
          name: 'ERP_${widget.docType.name}',
        );
        if (mounted) Navigator.pop(context, res);
      } else {
        await Printing.layoutPdf(
          onLayout: (format) async => bytes,
          name: 'ERP_${widget.docType.name}',
        );
        if (mounted) Navigator.pop(context, const PrintResult.success());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل الطباعة: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.print, color: Colors.blueAccent),
            const SizedBox(width: 8),
            Text(
              'معاينة الطباعة WYSIWYG — ${_docTypeName(widget.docType)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.star, color: Colors.amber),
            tooltip: 'حفظ كإعدادات مفضلة',
            onPressed: _saveAsDefaults,
          ),
          IconButton(
            icon: const Icon(Icons.settings_applications),
            tooltip: 'مدير القوالب',
            onPressed: () {
              TemplateManagerDialog.show(
                context,
                templates: _savedTemplates,
                onSaveTemplate: (t) => setState(() => _savedTemplates.add(t)),
                onDeleteTemplate: (id) => setState(() => _savedTemplates.removeWhere((t) => t.id == id)),
                onSelectTemplate: (t) => setState(() {
                  _currentConfig = t;
                  _selectedPaper = t.paperFormat;
                }),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context, const PrintResult.failure('تم إلغاء الطباعة')),
          ),
        ],
      ),
      body: Row(
        children: [
          // Sidebar Control Panel (Interactive Settings)
          SizedBox(
            width: 360,
            child: Card(
              margin: const EdgeInsets.all(8),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ListView(
                  children: [
                    const Text('إعدادات الطباعة والقالب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const Divider(),

                    // Preset Selector
                    DropdownButtonFormField<PrintTemplatePreset>(
                      initialValue: _currentConfig.resolvedPreset,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'قالب التصميم (Preset)', border: OutlineInputBorder()),
                      items: PrintTemplatePreset.allPresets.map((p) {
                        return DropdownMenuItem(value: p, child: Text(p.name, overflow: TextOverflow.ellipsis));
                      }).toList(),
                      onChanged: _onPresetChanged,
                    ),

                    const SizedBox(height: 12),

                    // Color Theme Selector
                    DropdownButtonFormField<ERPPrintTheme>(
                      initialValue: _currentConfig.resolvedTheme,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'ثيم الألوان (Color Theme)', border: OutlineInputBorder()),
                      items: ERPPrintTheme.allThemes.map((t) {
                        return DropdownMenuItem(value: t, child: Text(t.name, overflow: TextOverflow.ellipsis));
                      }).toList(),
                      onChanged: _onThemeChanged,
                    ),

                    const SizedBox(height: 12),

                    // Paper Format Selector
                    DropdownButtonFormField<PaperFormat>(
                      initialValue: _selectedPaper,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'مقاس الورق (Paper Size)', border: OutlineInputBorder()),
                      items: PaperFormatsCatalog.all.map((pf) {
                        return DropdownMenuItem(value: pf, child: Text(pf.name, overflow: TextOverflow.ellipsis));
                      }).toList(),
                      onChanged: _onPaperChanged,
                    ),

                    const SizedBox(height: 12),

                    // Orientation Selector
                    Row(
                      children: [
                        const Text('الاتجاه:', style: TextStyle(fontWeight: FontWeight.bold)),
                        const Spacer(),
                        Wrap(
                          spacing: 6,
                          children: [
                            ChoiceChip(
                              label: const Text('عمودي'),
                              selected: _selectedOrientation == PrintOrientation.portrait,
                              onSelected: (_) => setState(() => _selectedOrientation = PrintOrientation.portrait),
                            ),
                            ChoiceChip(
                              label: const Text('أفقي'),
                              selected: _selectedOrientation == PrintOrientation.landscape,
                              onSelected: (_) => setState(() => _selectedOrientation = PrintOrientation.landscape),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Printer Selection
                    if (_availablePrinters.isNotEmpty)
                      DropdownButtonFormField<PrinterInfo>(
                        initialValue: _selectedPrinter,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'الطابعة المستهدفة', border: OutlineInputBorder()),
                        items: _availablePrinters.map((p) {
                          return DropdownMenuItem(value: p, child: Text(p.name, overflow: TextOverflow.ellipsis));
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedPrinter = val),
                      ),

                    const SizedBox(height: 12),

                    // Copies counter
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('عدد النسخ:', style: TextStyle(fontWeight: FontWeight.bold)),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: _copies > 1 ? () => setState(() => _copies--) : null,
                            ),
                            Text('$_copies', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => setState(() => _copies++),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Margin Slider
                    Text('الهامش (mm): ${_marginMm.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Slider(
                      value: _marginMm,
                      min: 0.0,
                      max: 20.0,
                      divisions: 40,
                      onChanged: (val) => setState(() => _marginMm = val),
                    ),

                    const SizedBox(height: 8),

                    // Visibility Toggles
                    SwitchListTile(
                      title: const Text('إظهار الشعار'),
                      value: _currentConfig.showHeaderLogo,
                      onChanged: (v) => setState(() => _currentConfig = _currentConfig.copyWith(showHeaderLogo: v)),
                    ),
                    SwitchListTile(
                      title: const Text('إظهار كود QR'),
                      value: _currentConfig.showQRCode,
                      onChanged: (v) => setState(() => _currentConfig = _currentConfig.copyWith(showQRCode: v)),
                    ),
                    SwitchListTile(
                      title: const Text('إظهار تاريخ الطباعة'),
                      value: _currentConfig.showPrintTimestamp,
                      onChanged: (v) => setState(() => _currentConfig = _currentConfig.copyWith(showPrintTimestamp: v)),
                    ),
                    SwitchListTile(
                      title: const Text('إظهار أرقام الصفحات'),
                      value: _currentConfig.showPageNumbers,
                      onChanged: (v) => setState(() => _currentConfig = _currentConfig.copyWith(showPageNumbers: v)),
                    ),

                    const SizedBox(height: 12),

                    // Save as Default Preferences button
                    OutlinedButton.icon(
                      onPressed: _saveAsDefaults,
                      icon: const Icon(Icons.star, color: Colors.amber),
                      label: const Text('حفظ كإعدادات مفضلة (Save Defaults)'),
                    ),

                    const SizedBox(height: 12),

                    // Action Buttons
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _isPrinting ? null : _doPrint,
                      icon: _isPrinting
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.print),
                      label: const Text('طباعة الآن (Print Now)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),

                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      onPressed: _exportPdf,
                      icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
                      label: const Text('تصدير PDF (Export PDF)'),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Main Live PDF Preview Container
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: PdfPreview(
                build: (format) => _buildPdfBytes(format),
                useActions: true,
                allowPrinting: true,
                allowSharing: true,
                canChangeOrientation: false,
                canChangePageFormat: false,
                maxPageWidth: 700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _docTypeName(PrintDocumentType type) {
    switch (type) {
      case PrintDocumentType.salesInvoice:
        return 'فاتورة مبيعات';
      case PrintDocumentType.purchaseInvoice:
        return 'فاتورة شراء';
      case PrintDocumentType.installmentReceipt:
        return 'إيصال قسط';
      case PrintDocumentType.cashReceipt:
        return 'إيصال نقدية';
      case PrintDocumentType.paymentReceipt:
      case PrintDocumentType.paymentVoucher:
        return 'سند دفع / قبض';
      case PrintDocumentType.customerStatement:
        return 'كشف حساب عميل';
      case PrintDocumentType.supplierStatement:
        return 'كشف حساب مورد';
      case PrintDocumentType.barcodeLabel:
        return 'ملصقات باركود';
      case PrintDocumentType.inventoryReport:
        return 'تقرير المخزون';
      case PrintDocumentType.financialReport:
        return 'تقرير مالي';
      case PrintDocumentType.genericReport:
        return 'تقرير عام';
    }
  }
}
