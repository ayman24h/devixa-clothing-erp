// ===========================================================================
// PrintTemplatePreset — catalog of pre-designed ERP print layout configurations.
//
// Allows quick selection of visual styles: Classic, Modern, Minimal, Corporate,
// Thermal POS, Compact, Professional. Changing preset immediately rebuilds preview.
// ===========================================================================

import 'erp_print_theme.dart';
import 'paper_format.dart';
import 'paper_formats_catalog.dart';

class PrintTemplatePreset {
  const PrintTemplatePreset({
    required this.id,
    required this.name,
    required this.description,
    required this.theme,
    required this.defaultPaper,
    this.showHeaderLogo = true,
    this.showCompanyInfo = true,
    this.showTaxInfo = true,
    this.showFooterMessage = true,
    this.showPrintTimestamp = true,
    this.showPageNumbers = true,
    this.showQRCode = true,
    this.defaultMarginMm = 3.0,
  });

  final String id;
  final String name;
  final String description;
  final ERPPrintTheme theme;
  final PaperFormat defaultPaper;
  final bool showHeaderLogo;
  final bool showCompanyInfo;
  final bool showTaxInfo;
  final bool showFooterMessage;
  final bool showPrintTimestamp;
  final bool showPageNumbers;
  final bool showQRCode;
  final double defaultMarginMm;

  static const PrintTemplatePreset classic = PrintTemplatePreset(
    id: 'classic',
    name: 'كلاسيكي (Classic)',
    description: 'تصميم رسمي متوازن يناسب جميع المستندات',
    theme: ERPPrintTheme.classicMonochrome,
    defaultPaper: PaperFormatsCatalog.a4Portrait,
    defaultMarginMm: 5.0,
  );

  static const PrintTemplatePreset modern = PrintTemplatePreset(
    id: 'modern',
    name: 'مودرن (Modern)',
    description: 'تصميم عصري مع ألوان زمردية ومستطيلات دائرية',
    theme: ERPPrintTheme.modernEmerald,
    defaultPaper: PaperFormatsCatalog.a4Portrait,
    defaultMarginMm: 4.0,
  );

  static const PrintTemplatePreset minimal = PrintTemplatePreset(
    id: 'minimal',
    name: 'بسيط (Minimal)',
    description: 'تصميم بسيط ونظيف يُركز على البيانات دون زوائد',
    theme: ERPPrintTheme.minimalSilver,
    defaultPaper: PaperFormatsCatalog.receipt80,
    defaultMarginMm: 2.0,
    showHeaderLogo: false,
  );

  static const PrintTemplatePreset corporate = PrintTemplatePreset(
    id: 'corporate',
    name: 'شركات (Corporate)',
    description: 'تصميم كحلي فخم مخصص للفواتير والميزانيات الكبيرة',
    theme: ERPPrintTheme.corporateNavy,
    defaultPaper: PaperFormatsCatalog.a4Portrait,
    defaultMarginMm: 6.0,
  );

  static const PrintTemplatePreset thermalPOS = PrintTemplatePreset(
    id: 'thermal_pos',
    name: 'حراري طابعات كاشير (Thermal POS)',
    description: 'مُحسَّن خصيصاً لطابعات الإيصالات 80mm و58mm بأعلى خطوط عريضة',
    theme: ERPPrintTheme.thermalPOS,
    defaultPaper: PaperFormatsCatalog.receipt80,
    defaultMarginMm: 1.5,
    showPageNumbers: false,
  );

  static const PrintTemplatePreset compact = PrintTemplatePreset(
    id: 'compact',
    name: 'مدمج (Compact)',
    description: 'تصميم مكثف يستوعب أكبر عدد من الأصناف في صفحة واحدة',
    theme: ERPPrintTheme.compact,
    defaultPaper: PaperFormatsCatalog.receipt58,
    defaultMarginMm: 1.0,
    showHeaderLogo: false,
  );

  static const PrintTemplatePreset professional = PrintTemplatePreset(
    id: 'professional',
    name: 'احترافي ERP (Professional)',
    description: 'شكل قياسي أنيق مشابه لأنظمة Odoo وSAP Business One',
    theme: ERPPrintTheme.corporateNavy,
    defaultPaper: PaperFormatsCatalog.a4Portrait,
    defaultMarginMm: 4.0,
  );

  static const List<PrintTemplatePreset> allPresets = [
    classic,
    modern,
    minimal,
    corporate,
    thermalPOS,
    compact,
    professional,
  ];

  static PrintTemplatePreset findById(String? id) {
    if (id == null) return classic;
    return allPresets.firstWhere(
      (p) => p.id == id,
      orElse: () => classic,
    );
  }
}
