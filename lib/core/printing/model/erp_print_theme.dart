// ===========================================================================
// ERPPrintTheme — design system tokens for high-performance PDF rendering.
//
// Controls colors, typography scale, border styles, header fills, and container
// highlights across sheet and thermal layouts.
// ===========================================================================

import 'package:pdf/pdf.dart';

class ERPPrintTheme {
  const ERPPrintTheme({
    required this.id,
    required this.name,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.textColor,
    required this.textMutedColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.headerFillColor,
    required this.headerTextColor,
    required this.highlightFillColor,
    this.fontScale = 1.0,
    this.useBoldByDefault = true,
  });

  final String id;
  final String name;
  final PdfColor primaryColor;
  final PdfColor secondaryColor;
  final PdfColor accentColor;
  final PdfColor textColor;
  final PdfColor textMutedColor;
  final PdfColor backgroundColor;
  final PdfColor borderColor;
  final PdfColor headerFillColor;
  final PdfColor headerTextColor;
  final PdfColor highlightFillColor;
  final double fontScale;
  final bool useBoldByDefault;

  /// Classic Black & White Monochromatic Theme
  static const ERPPrintTheme classicMonochrome = ERPPrintTheme(
    id: 'classic',
    name: 'كلاسيكي (أسود وأبيض)',
    primaryColor: PdfColors.black,
    secondaryColor: PdfColors.grey800,
    accentColor: PdfColors.grey900,
    textColor: PdfColors.black,
    textMutedColor: PdfColors.grey700,
    backgroundColor: PdfColors.white,
    borderColor: PdfColors.grey400,
    headerFillColor: PdfColors.grey200,
    headerTextColor: PdfColors.black,
    highlightFillColor: PdfColors.grey100,
  );

  /// ERP Corporate Navy Theme
  static const ERPPrintTheme corporateNavy = ERPPrintTheme(
    id: 'corporate',
    name: 'كوبوريت نيڤي (شركات)',
    primaryColor: PdfColor.fromInt(0xFF0A2540),
    secondaryColor: PdfColor.fromInt(0xFF32325D),
    accentColor: PdfColor.fromInt(0xFF635BFF),
    textColor: PdfColor.fromInt(0xFF0D1B2A),
    textMutedColor: PdfColor.fromInt(0xFF4A5568),
    backgroundColor: PdfColors.white,
    borderColor: PdfColor.fromInt(0xFFCBD5E0),
    headerFillColor: PdfColor.fromInt(0xFF0A2540),
    headerTextColor: PdfColors.white,
    highlightFillColor: PdfColor.fromInt(0xFFF7FAFC),
  );

  /// Modern Emerald Green Theme
  static const ERPPrintTheme modernEmerald = ERPPrintTheme(
    id: 'modern',
    name: 'مودرن إمرالد (زمردي)',
    primaryColor: PdfColor.fromInt(0xFF059669),
    secondaryColor: PdfColor.fromInt(0xFF047857),
    accentColor: PdfColor.fromInt(0xFF10B981),
    textColor: PdfColor.fromInt(0xFF111827),
    textMutedColor: PdfColor.fromInt(0xFF4B5563),
    backgroundColor: PdfColors.white,
    borderColor: PdfColor.fromInt(0xFFD1D5DB),
    headerFillColor: PdfColor.fromInt(0xFFECFDF5),
    headerTextColor: PdfColor.fromInt(0xFF065F46),
    highlightFillColor: PdfColor.fromInt(0xFFF0FDF4),
  );

  /// Minimal Silver Theme
  static const ERPPrintTheme minimalSilver = ERPPrintTheme(
    id: 'minimal',
    name: 'مينيمال سيلفر (بسيط)',
    primaryColor: PdfColor.fromInt(0xFF334155),
    secondaryColor: PdfColor.fromInt(0xFF475569),
    accentColor: PdfColor.fromInt(0xFF0EA5E9),
    textColor: PdfColor.fromInt(0xFF0F172A),
    textMutedColor: PdfColor.fromInt(0xFF64748B),
    backgroundColor: PdfColors.white,
    borderColor: PdfColor.fromInt(0xFFE2E8F0),
    headerFillColor: PdfColor.fromInt(0xFFF8FAFC),
    headerTextColor: PdfColor.fromInt(0xFF0F172A),
    highlightFillColor: PdfColor.fromInt(0xFFF1F5F9),
  );

  /// High Contrast Thermal Theme (pure black/white for thermal rolls)
  static const ERPPrintTheme thermalPOS = ERPPrintTheme(
    id: 'thermal_pos',
    name: 'حراري عال التباين (POS Thermal)',
    primaryColor: PdfColors.black,
    secondaryColor: PdfColors.black,
    accentColor: PdfColors.black,
    textColor: PdfColors.black,
    textMutedColor: PdfColors.black,
    backgroundColor: PdfColors.white,
    borderColor: PdfColors.black,
    headerFillColor: PdfColors.black,
    headerTextColor: PdfColors.white,
    highlightFillColor: PdfColors.grey200,
    useBoldByDefault: true,
  );

  /// Compact ERP Theme
  static const ERPPrintTheme compact = ERPPrintTheme(
    id: 'compact',
    name: 'مدمج (مُوفِّر للمساحة)',
    primaryColor: PdfColor.fromInt(0xFF1E293B),
    secondaryColor: PdfColor.fromInt(0xFF334155),
    accentColor: PdfColor.fromInt(0xFF2563EB),
    textColor: PdfColors.black,
    textMutedColor: PdfColor.fromInt(0xFF475569),
    backgroundColor: PdfColors.white,
    borderColor: PdfColor.fromInt(0xFFCBD5E1),
    headerFillColor: PdfColor.fromInt(0xFFE2E8F0),
    headerTextColor: PdfColor.fromInt(0xFF0F172A),
    highlightFillColor: PdfColor.fromInt(0xFFF8FAFC),
    fontScale: 0.9,
  );

  /// List of all pre-packaged ERP Themes.
  static const List<ERPPrintTheme> allThemes = [
    classicMonochrome,
    corporateNavy,
    modernEmerald,
    minimalSilver,
    thermalPOS,
    compact,
  ];

  static ERPPrintTheme findById(String? id) {
    if (id == null) return classicMonochrome;
    return allThemes.firstWhere(
      (t) => t.id == id,
      orElse: () => classicMonochrome,
    );
  }
}
