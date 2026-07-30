// ===========================================================================
// PrintTemplateMapper — DB PrintTemplate row → domain PrintTemplateConfig.
//
// The only place that translates a persisted paper-size token into a concrete
// PaperFormat. Known catalog formats keep their tuned geometry; only `custom`
// uses the row's width/height/margin. (Per-edge margin editing arrives with the
// Template Management UI in a later step.)
// ===========================================================================

import '../../../database/app_database.dart' as db;
import '../model/edge_insets_mm.dart';
import '../model/paper_format.dart';
import '../model/paper_formats_catalog.dart';
import '../model/print_template_config.dart';

class PrintTemplateMapper {
  const PrintTemplateMapper();

  PrintTemplateConfig toConfig(db.PrintTemplate row) {
    return PrintTemplateConfig(
      id: row.id,
      name: row.name,
      documentType: row.documentType,
      paperFormat: _paperFormat(row),
      settingsJson: row.settings,
      isDefault: row.isDefault,
    );
  }

  PaperFormat _paperFormat(db.PrintTemplate row) {
    switch (row.paperSize) {
      case 'receipt_58':
        return PaperFormatsCatalog.receipt58;
      case 'receipt_80':
        return PaperFormatsCatalog.receipt80;
      case 'a4':
      case 'a4_portrait':
        return PaperFormatsCatalog.a4Portrait;
      case 'a4_landscape':
        return PaperFormatsCatalog.a4Landscape;
      case 'a5':
        return const PaperFormat(
          id: 'a5_portrait',
          name: 'A5',
          widthMm: 148,
          heightMm: 210,
          margins: EdgeInsetsMm.all(10),
        );
      case 'label_40x30':
        return PaperFormatsCatalog.label40x30;
      case 'label_50x40':
        return PaperFormatsCatalog.label50x40;
      case 'label_60x40':
        return PaperFormatsCatalog.label60x40;
      case 'label_100x150':
        return PaperFormatsCatalog.label100x150;
      case 'custom':
        return PaperFormat(
          id: 'custom',
          name: 'Custom',
          widthMm: row.customWidth ?? 80,
          heightMm: row.customHeight ?? 120,
          margins: EdgeInsetsMm.all(row.margin),
        );
      default:
        // Unknown token — safe default to 80mm thermal receipt.
        return PaperFormatsCatalog.receipt80;
    }
  }
}
