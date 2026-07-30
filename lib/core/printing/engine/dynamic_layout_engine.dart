// ===========================================================================
// DynamicLayoutEngine — Smart Layout Transformation Engine for ERP Printing.
//
// Eliminates fixed templates and hardcoded `if (paper == A4)` conditions.
// Analyzes document type, paper dimensions, orientation, and margins to
// dynamically select the optimal layout mode:
//   • A4 Landscape / Portrait → Full ERP tabular layout
//   • 80mm Thermal → Compact table or stacked card layout
//   • 58mm Thermal → Stacked item card layout with high-contrast text
//   • Barcode Label → Centered auto-scaled label card
// ===========================================================================

import '../model/paper_format.dart';
import '../print_data_models.dart';

/// Media form factors derived from physical width and flags.
enum PaperFormFactor {
  thermal58,
  thermal80,
  sheetPortrait,
  sheetLandscape,
  barcodeLabel,
  custom,
}

/// Dynamic rendering strategy chosen by the Layout Engine.
enum RenderLayoutMode {
  erpTable,
  compactGrid,
  stackedCards,
  barcodeCard,
}

class DynamicLayoutEngine {
  const DynamicLayoutEngine();

  /// Determine the form factor of the current paper format.
  PaperFormFactor detectFormFactor(PaperFormat format) {
    if (format.id.contains('label') ||
        (!format.continuousRoll && format.effectiveWidthMm <= 65 && format.effectiveHeightMm <= 65)) {
      return PaperFormFactor.barcodeLabel;
    }

    final width = format.effectiveWidthMm;
    if (width <= 60) {
      return PaperFormFactor.thermal58;
    } else if (width <= 88) {
      return PaperFormFactor.thermal80;
    } else if (format.orientation.isLandscape) {
      return PaperFormFactor.sheetLandscape;
    } else if (width > 120) {
      return PaperFormFactor.sheetPortrait;
    } else {
      return PaperFormFactor.custom;
    }
  }

  /// Resolve the layout mode for a given document type and paper format.
  RenderLayoutMode resolveLayoutMode(PrintDocumentType docType, PaperFormat format) {
    final formFactor = detectFormFactor(format);

    if (docType == PrintDocumentType.barcodeLabel || formFactor == PaperFormFactor.barcodeLabel) {
      return RenderLayoutMode.barcodeCard;
    }

    switch (formFactor) {
      case PaperFormFactor.thermal58:
        return RenderLayoutMode.stackedCards;
      case PaperFormFactor.thermal80:
        if (docType == PrintDocumentType.inventoryReport ||
            docType == PrintDocumentType.financialReport ||
            docType == PrintDocumentType.genericReport) {
          return RenderLayoutMode.stackedCards;
        }
        return RenderLayoutMode.stackedCards;
      case PaperFormFactor.sheetLandscape:
        return RenderLayoutMode.erpTable;
      case PaperFormFactor.sheetPortrait:
      case PaperFormFactor.custom:
      default:
        return RenderLayoutMode.erpTable;
    }
  }

  /// Calculates content height in mm for continuous rolls to prevent clipping & blank feeding.
  double estimateRollContentHeightMm({
    required int itemCount,
    required bool hasHeader,
    required bool hasFooter,
    required bool hasNotes,
    double baseHeaderHeight = 55.0,
    double perItemHeight = 22.0,
    double totalsHeight = 75.0,
    double baseFooterHeight = 55.0,
  }) {
    double h = totalsHeight;
    if (hasHeader) h += baseHeaderHeight;
    h += (itemCount * perItemHeight);
    if (hasNotes) h += 20.0;
    if (hasFooter) h += baseFooterHeight;
    return h.clamp(160.0, 3000.0);
  }
}
