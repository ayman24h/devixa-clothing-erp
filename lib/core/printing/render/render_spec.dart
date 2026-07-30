// ===========================================================================
// RenderSpec — complete context passed into document renderers.
//
// Carries resolved PaperFormat, pre-loaded fonts, template configuration,
// company settings (AppSettingsEntity), and pre-loaded logo image bytes.
// ===========================================================================

import 'package:pdf/widgets.dart' as pw;

import '../../../features/settings/domain/entities/settings_entities.dart';
import '../model/erp_print_theme.dart';
import '../model/paper_format.dart';
import '../model/print_template_config.dart';
import 'pdf_font_provider.dart';

class RenderSpec {
  const RenderSpec({
    required this.paperFormat,
    required this.regularFont,
    required this.boldFont,
    this.templateConfig,
    this.appSettings,
    this.logoImage,
  });

  final PaperFormat paperFormat;
  final pw.Font regularFont;
  final pw.Font boldFont;
  final PrintTemplateConfig? templateConfig;
  final AppSettingsEntity? appSettings;
  final pw.MemoryImage? logoImage;

  ERPPrintTheme get printTheme =>
      templateConfig?.resolvedTheme ?? ERPPrintTheme.classicMonochrome;

  pw.ThemeData get theme =>
      pw.ThemeData.withFont(base: boldFont, bold: boldFont);

  static Future<RenderSpec> create(
    PaperFormat paperFormat,
    PdfFontProvider fonts, {
    PrintTemplateConfig? config,
    AppSettingsEntity? appSettings,
    pw.MemoryImage? logoImage,
  }) async {
    final (regular, bold) = await fonts.both();
    return RenderSpec(
      paperFormat: paperFormat,
      regularFont: regular,
      boldFont: bold,
      templateConfig: config,
      appSettings: appSettings,
      logoImage: logoImage,
    );
  }

  RenderSpec copyWith({
    PaperFormat? paperFormat,
    pw.Font? regularFont,
    pw.Font? boldFont,
    PrintTemplateConfig? templateConfig,
    AppSettingsEntity? appSettings,
    pw.MemoryImage? logoImage,
  }) {
    return RenderSpec(
      paperFormat: paperFormat ?? this.paperFormat,
      regularFont: regularFont ?? this.regularFont,
      boldFont: boldFont ?? this.boldFont,
      templateConfig: templateConfig ?? this.templateConfig,
      appSettings: appSettings ?? this.appSettings,
      logoImage: logoImage ?? this.logoImage,
    );
  }
}
