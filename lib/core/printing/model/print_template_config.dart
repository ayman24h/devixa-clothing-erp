// ===========================================================================
// PrintTemplateConfig — a resolved, immutable print-template configuration.
//
// Incorporates paper geometry, visual preset, color theme, typography scaling,
// element visibilities, and custom JSON serialization.
// ===========================================================================

import 'dart:convert';
import 'erp_print_theme.dart';
import 'paper_format.dart';
import 'paper_formats_catalog.dart';
import 'print_template_preset.dart';

class PrintTemplateConfig {
  const PrintTemplateConfig({
    this.id,
    required this.name,
    required this.documentType,
    required this.paperFormat,
    this.presetId = 'classic',
    this.themeId = 'classic',
    this.fontScale = 1.0,
    this.useBoldByDefault = true,
    this.showHeaderLogo = true,
    this.showCompanyInfo = true,
    this.showTaxInfo = true,
    this.showFooterMessage = true,
    this.showPrintTimestamp = true,
    this.showPageNumbers = true,
    this.showQRCode = true,
    this.customFooterNote,
    this.settingsJson,
    this.isDefault = false,
  });

  final int? id;
  final String name;
  final String documentType;
  final PaperFormat paperFormat;
  final String presetId;
  final String themeId;
  final double fontScale;
  final bool useBoldByDefault;
  final bool showHeaderLogo;
  final bool showCompanyInfo;
  final bool showTaxInfo;
  final bool showFooterMessage;
  final bool showPrintTimestamp;
  final bool showPageNumbers;
  final bool showQRCode;
  final String? customFooterNote;
  final String? settingsJson;
  final bool isDefault;

  ERPPrintTheme get resolvedTheme => ERPPrintTheme.findById(themeId);
  PrintTemplatePreset get resolvedPreset => PrintTemplatePreset.findById(presetId);

  PrintTemplateConfig copyWith({
    int? id,
    String? name,
    String? documentType,
    PaperFormat? paperFormat,
    String? presetId,
    String? themeId,
    double? fontScale,
    bool? useBoldByDefault,
    bool? showHeaderLogo,
    bool? showCompanyInfo,
    bool? showTaxInfo,
    bool? showFooterMessage,
    bool? showPrintTimestamp,
    bool? showPageNumbers,
    bool? showQRCode,
    String? customFooterNote,
    String? settingsJson,
    bool? isDefault,
  }) {
    return PrintTemplateConfig(
      id: id ?? this.id,
      name: name ?? this.name,
      documentType: documentType ?? this.documentType,
      paperFormat: paperFormat ?? this.paperFormat,
      presetId: presetId ?? this.presetId,
      themeId: themeId ?? this.themeId,
      fontScale: fontScale ?? this.fontScale,
      useBoldByDefault: useBoldByDefault ?? this.useBoldByDefault,
      showHeaderLogo: showHeaderLogo ?? this.showHeaderLogo,
      showCompanyInfo: showCompanyInfo ?? this.showCompanyInfo,
      showTaxInfo: showTaxInfo ?? this.showTaxInfo,
      showFooterMessage: showFooterMessage ?? this.showFooterMessage,
      showPrintTimestamp: showPrintTimestamp ?? this.showPrintTimestamp,
      showPageNumbers: showPageNumbers ?? this.showPageNumbers,
      showQRCode: showQRCode ?? this.showQRCode,
      customFooterNote: customFooterNote ?? this.customFooterNote,
      settingsJson: settingsJson ?? this.settingsJson,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'documentType': documentType,
      'paperId': paperFormat.id,
      'presetId': presetId,
      'themeId': themeId,
      'fontScale': fontScale,
      'useBoldByDefault': useBoldByDefault,
      'showHeaderLogo': showHeaderLogo,
      'showCompanyInfo': showCompanyInfo,
      'showTaxInfo': showTaxInfo,
      'showFooterMessage': showFooterMessage,
      'showPrintTimestamp': showPrintTimestamp,
      'showPageNumbers': showPageNumbers,
      'showQRCode': showQRCode,
      if (customFooterNote != null) 'customFooterNote': customFooterNote,
      'isDefault': isDefault,
    };
  }

  factory PrintTemplateConfig.fromJson(Map<String, dynamic> json) {
    final paperId = json['paperId'] as String? ?? 'a4_portrait';
    final paperFormat = PaperFormatsCatalog.byId(paperId) ?? PaperFormatsCatalog.a4Portrait;
    return PrintTemplateConfig(
      id: json['id'] as int?,
      name: json['name'] as String? ?? 'قالب مخصص',
      documentType: json['documentType'] as String? ?? 'sales_invoice',
      paperFormat: paperFormat,
      presetId: json['presetId'] as String? ?? 'classic',
      themeId: json['themeId'] as String? ?? 'classic',
      fontScale: (json['fontScale'] as num?)?.toDouble() ?? 1.0,
      useBoldByDefault: json['useBoldByDefault'] as bool? ?? true,
      showHeaderLogo: json['showHeaderLogo'] as bool? ?? true,
      showCompanyInfo: json['showCompanyInfo'] as bool? ?? true,
      showTaxInfo: json['showTaxInfo'] as bool? ?? true,
      showFooterMessage: json['showFooterMessage'] as bool? ?? true,
      showPrintTimestamp: json['showPrintTimestamp'] as bool? ?? true,
      showPageNumbers: json['showPageNumbers'] as bool? ?? true,
      showQRCode: json['showQRCode'] as bool? ?? true,
      customFooterNote: json['customFooterNote'] as String?,
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }

  String toRawJson() => jsonEncode(toJson());

  factory PrintTemplateConfig.fromRawJson(String source) =>
      PrintTemplateConfig.fromJson(jsonDecode(source) as Map<String, dynamic>);

  @override
  String toString() =>
      'PrintTemplateConfig($id, $name, $documentType, paper:${paperFormat.id}, preset:$presetId)';
}
