// ===========================================================================
// PrinterResolver — resolves which PrinterProfile drives a print job.
//
// Resolution order (routing is by CAPABILITY, never by printer brand):
//   1. Explicitly assigned profile id (from the PrintAssignment), if valid.
//   2. The default profile, if it supports the required capability.
//   3. The first profile that supports the required capability.
//   4. An ephemeral profile on the OS default printer (first-run fallback so
//      printing works out of the box before anything is configured).
// ===========================================================================

import '../data/printer_profiles_repository.dart';
import '../model/paper_format.dart';
import '../model/printer_capabilities.dart';
import '../model/printer_profile.dart';
import '../printer/printer_adapter.dart';

class PrinterResolver {
  const PrinterResolver(this._profiles, this._adapter);

  final PrinterProfilesRepository _profiles;
  final PrinterAdapter _adapter;

  Future<PrinterProfile> resolve({
    int? assignedProfileId,
    required bool Function(PrinterCapabilities) supports,
    required PaperFormat fallbackPaper,
  }) async {
    if (assignedProfileId != null) {
      final byId = (await _profiles.getById(assignedProfileId)).dataOrNull;
      if (byId != null) return byId;
    }

    final def = (await _profiles.getDefault()).dataOrNull;
    if (def != null && supports(def.capabilities)) return def;

    final all =
        (await _profiles.getAll()).dataOrNull ?? const <PrinterProfile>[];
    for (final p in all) {
      if (supports(p.capabilities)) return p;
    }

    // Nothing configured yet — build an ephemeral profile on the OS default
    // printer so first-run printing still works out of the box.
    final os = await _adapter.defaultPrinter();
    return PrinterProfile(
      name: 'Default',
      printerName: os?.name ?? '',
      paperFormat: fallbackPaper,
      capabilities: const PrinterCapabilities(
        receiptSupported: true,
        invoiceSupported: true,
        barcodeSupported: true,
        statementSupported: true,
      ),
    );
  }
}
