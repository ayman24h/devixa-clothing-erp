// ===========================================================================
// AppPdfFonts — offline-first Arabic PDF font loader (single source of truth).
//
// Root-cause fix: every previous printing path loaded fonts via
// `PdfGoogleFonts.cairoRegular()` — an HTTP download. This app is an
// OFFLINE-FIRST ERP, so any counter without internet would fail/hang on print.
//
// This loader reads the Cairo TTFs bundled in `assets/fonts/` (see pubspec.yaml)
// exactly once and caches the parsed `pw.Font` instances for the process.
//
// Arabic shaping + RTL:
//   • Cairo contains the full Arabic glyph set, so the `pdf` package shapes
//     Arabic correctly as long as the renderer sets `textDirection: rtl`
//     (all our renderers already do). No extra configuration is required.
//
// Fallback:
//   • If the .ttf assets are missing (e.g. a dev checkout before the font
//     files are dropped in), we log a loud warning and fall back to the online
//     Google Fonts loader so the app still runs. In production the bundled
//     assets MUST be present so printing is 100% offline.
// ===========================================================================

import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class AppPdfFonts {
  AppPdfFonts._();

  /// Bundled asset paths (declared under `flutter: assets:` in pubspec.yaml).
  static const String regularAsset = 'assets/fonts/Cairo-Regular.ttf';
  static const String boldAsset = 'assets/fonts/Cairo-Bold.ttf';

  static pw.Font? _regular;
  static pw.Font? _bold;

  /// Regular Cairo font (cached).
  static Future<pw.Font> regular() async =>
      _regular ??= await _load(regularAsset, bold: false);

  /// Bold Cairo font (cached).
  static Future<pw.Font> bold() async =>
      _bold ??= await _load(boldAsset, bold: true);

  /// Load both fonts at once (used when building a RenderSpec).
  static Future<(pw.Font regular, pw.Font bold)> both() async {
    final r = await regular();
    final b = await bold();
    return (r, b);
  }

  /// Clear the cache (useful in tests).
  static void reset() {
    _regular = null;
    _bold = null;
  }

  static Future<pw.Font> _load(String asset, {required bool bold}) async {
    try {
      final ByteData data = await rootBundle.load(asset);
      return pw.Font.ttf(data);
    } catch (e) {
      // ignore: avoid_print
      print(
        '⚠️ [AppPdfFonts] Bundled font "$asset" not found ($e). '
        'Place Cairo-Regular.ttf and Cairo-Bold.ttf in assets/fonts/ and add '
        'them under `flutter: assets:` in pubspec.yaml. Falling back to online '
        'Google Fonts (requires internet — NOT offline safe).',
      );
      return bold
          ? await PdfGoogleFonts.cairoBold()
          : await PdfGoogleFonts.cairoRegular();
    }
  }
}
