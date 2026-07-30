// ===========================================================================
// PrintPreferencesService — Local Persistence for User Print Defaults.
//
// Single Responsibility:
//   Saves and loads default print preferences (paper format, printer, copies,
//   orientation, margins, preset, theme, visibilities, and print workflow mode)
//   using SharedPreferences.
// ===========================================================================

import 'package:shared_preferences/shared_preferences.dart';

import '../model/edge_insets_mm.dart';
import '../model/erp_print_theme.dart';
import '../model/paper_format.dart';
import '../model/paper_formats_catalog.dart';
import '../model/print_orientation.dart';
import '../model/print_template_config.dart';
import '../model/print_template_preset.dart';

enum PrintWorkflowMode {
  preview, // Always open WYSIWYG Preview Dialog
  direct,  // Always print directly to default printer
  ask,     // Ask user (Direct vs Preview) on each print action
}

class PrintPreferencesService {
  PrintPreferencesService._();

  static const String _keyPaperId = 'pref_print_paper_id';
  static const String _keyOrientation = 'pref_print_orientation';
  static const String _keyCopies = 'pref_print_copies';
  static const String _keyMarginMm = 'pref_print_margin_mm';
  static const String _keyPresetId = 'pref_print_preset_id';
  static const String _keyThemeId = 'pref_print_theme_id';
  static const String _keyShowLogo = 'pref_print_show_logo';
  static const String _keyShowQR = 'pref_print_show_qr';
  static const String _keyShowTimestamp = 'pref_print_show_timestamp';
  static const String _keyShowPageNumbers = 'pref_print_show_pagenumbers';
  static const String _keyWorkflowMode = 'pref_print_workflow_mode';

  /// Save preferred default print settings.
  static Future<void> saveDefaults({
    required PaperFormat paperFormat,
    required PrintOrientation orientation,
    required int copies,
    required double marginMm,
    required PrintTemplateConfig config,
    PrintWorkflowMode? workflowMode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPaperId, paperFormat.id);
    await prefs.setString(_keyOrientation, orientation.name);
    await prefs.setInt(_keyCopies, copies);
    await prefs.setDouble(_keyMarginMm, marginMm);
    await prefs.setString(_keyPresetId, config.resolvedPreset.id);
    await prefs.setString(_keyThemeId, config.resolvedTheme.id);
    await prefs.setBool(_keyShowLogo, config.showHeaderLogo);
    await prefs.setBool(_keyShowQR, config.showQRCode);
    await prefs.setBool(_keyShowTimestamp, config.showPrintTimestamp);
    await prefs.setBool(_keyShowPageNumbers, config.showPageNumbers);
    if (workflowMode != null) {
      await prefs.setString(_keyWorkflowMode, workflowMode.name);
    }
  }

  /// Load preferred default paper format.
  static Future<PaperFormat> loadPaperFormat() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_keyPaperId);
    if (id != null) {
      final pf = PaperFormatsCatalog.byId(id);
      if (pf != null) return pf;
    }
    return PaperFormatsCatalog.receipt80;
  }

  /// Load preferred default print orientation.
  static Future<PrintOrientation> loadOrientation() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_keyOrientation);
    if (name == 'landscape') return PrintOrientation.landscape;
    return PrintOrientation.portrait;
  }

  /// Load preferred default copies count.
  static Future<int> loadCopies() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyCopies) ?? 1;
  }

  /// Load preferred default margin in mm.
  static Future<double> loadMarginMm() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyMarginMm) ?? 4.0;
  }

  /// Load preferred template configuration.
  static Future<PrintTemplateConfig> loadTemplateConfig(String docType) async {
    final prefs = await SharedPreferences.getInstance();
    final presetId = prefs.getString(_keyPresetId) ?? PrintTemplatePreset.thermalPOS.id;
    final themeId = prefs.getString(_keyThemeId) ?? ERPPrintTheme.thermalPOS.id;
    final paper = await loadPaperFormat();

    return PrintTemplateConfig(
      name: 'مفضل المستعمل',
      documentType: docType,
      paperFormat: paper,
      presetId: presetId,
      themeId: themeId,
      showHeaderLogo: prefs.getBool(_keyShowLogo) ?? true,
      showQRCode: prefs.getBool(_keyShowQR) ?? true,
      showPrintTimestamp: prefs.getBool(_keyShowTimestamp) ?? true,
      showPageNumbers: prefs.getBool(_keyShowPageNumbers) ?? true,
    );
  }

  /// Load current workflow mode (default: ask).
  static Future<PrintWorkflowMode> loadWorkflowMode() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString(_keyWorkflowMode);
    switch (mode) {
      case 'direct':
        return PrintWorkflowMode.direct;
      case 'preview':
        return PrintWorkflowMode.preview;
      case 'ask':
      default:
        return PrintWorkflowMode.ask;
    }
  }

  /// Save workflow mode preference.
  static Future<void> saveWorkflowMode(PrintWorkflowMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyWorkflowMode, mode.name);
  }
}
