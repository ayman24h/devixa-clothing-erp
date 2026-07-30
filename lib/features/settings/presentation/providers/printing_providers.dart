import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../core/printing/data/print_assignments_repository.dart';
import '../../../../core/printing/data/print_templates_repository.dart';
import '../../../../core/printing/data/printer_profiles_repository.dart';
import '../../../../core/printing/manager/print_manager.dart';
import '../../../../core/printing/model/print_assignment.dart';
import '../../../../core/printing/model/print_template_config.dart';
import '../../../../core/printing/model/printer_profile.dart';
import '../../../../core/printing/printer/print_types.dart';

// ---- Facades over the DI container (single wiring point for the UI) ----

final printManagerProvider = Provider<PrintManager>((_) => sl<PrintManager>());

final printerProfilesRepoProvider =
    Provider<PrinterProfilesRepository>((_) => sl<PrinterProfilesRepository>());

final printAssignmentsRepoProvider =
    Provider<PrintAssignmentsRepository>((_) => sl<PrintAssignmentsRepository>());

final printTemplatesRepoProvider =
    Provider<PrintTemplatesRepository>((_) => sl<PrintTemplatesRepository>());

// ---- Data providers ----

/// Printers installed on the Windows machine (detected via the print adapter).
final installedPrintersProvider =
    FutureProvider.autoDispose<List<PrinterInfo>>((ref) async {
  return ref.watch(printManagerProvider).listPrinters();
});

/// Configured printer profiles (DB-backed).
final printerProfilesListProvider =
    FutureProvider.autoDispose<List<PrinterProfile>>((ref) async {
  final res = await ref.watch(printerProfilesRepoProvider).getAll();
  return res.when(
    success: (l) => l,
    failure: (f) => throw Exception(f.message),
  );
});

/// Global print assignments (DocumentType → Template + Printer).
final printAssignmentsListProvider =
    FutureProvider.autoDispose<List<PrintAssignment>>((ref) async {
  final res = await ref.watch(printAssignmentsRepoProvider).getAllGlobal();
  return res.when(
    success: (l) => l,
    failure: (f) => throw Exception(f.message),
  );
});

/// Resolved print templates (used by the Assignments editor for its dropdowns).
final corePrintTemplatesProvider =
    FutureProvider.autoDispose<List<PrintTemplateConfig>>((ref) async {
  final res = await ref.watch(printTemplatesRepoProvider).getAll();
  return res.when(
    success: (l) => l,
    failure: (f) => throw Exception(f.message),
  );
});
