import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants/db_constants.dart';
import '../core/services/backup_service.dart';
import '../core/services/barcode_service.dart';
import '../core/services/first_run_service.dart';
import '../core/services/notification_service.dart';
import '../core/printing/data/printer_profiles_repository.dart';
import '../core/printing/data/print_templates_repository.dart';
import '../core/printing/data/print_assignments_repository.dart';
import '../core/printing/manager/print_manager.dart';
import '../core/printing/manager/template_resolver.dart';
import '../core/printing/manager/printer_resolver.dart';
import '../core/printing/printer/printer_adapter.dart';
import '../core/printing/printer/printing_package_adapter.dart';
import '../core/printing/render/pdf_font_provider.dart';
import '../core/services/scanner_service.dart';
import '../core/services/storage_service.dart';
import '../database/app_database.dart';
import '../database/seeds/initial_seed.dart';

/// Global Service Locator instance backed by GetIt.
final GetIt sl = GetIt.instance;

/// Responsible for initializing system infrastructure, database bindings, and dependency injection before UI startup.
///
/// Workflow:
/// 1. Verifies first-run setup status via [FirstRunService]; purges legacy database if setup is pending.
/// 2. Instantiates and registers Drift SQLite database [AppDatabase].
/// 3. Executes initial data seeding via [InitialSeed] (roles, permissions, default branch, print templates).
/// 4. Registers core utility services (Storage, Barcode, Hardware Scanner).
/// 5. Registers printing infrastructure repositories, resolvers, font provider, and [PrintManager].
/// 6. Registers administrative services (Backup, System Notifications).
class AppInitializer {
  AppInitializer._();

  /// Executes asynchronous startup initialization tasks and populates the GetIt service locator.
  static Future<void> init() async {
    final logger = Logger();
    sl.registerSingleton<Logger>(logger);

    // 1) Validate first-run completion state — purge stale database file on uninitialized first run
    final isFirstRunCompleted = await FirstRunService.isFirstRunCompleted();
    if (!isFirstRunCompleted) {
      final dir = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(dir.path, DbConstants.databaseName));
      if (await dbFile.exists()) {
        await dbFile.delete();
        logger.i('Old database deleted — starting fresh setup.');
      }
    }

    // 2) Initialize Drift / SQLite database engine
    final db = AppDatabase();
    sl.registerSingleton<AppDatabase>(db);

    // 3) Seed default seed data (Roles, Permissions, Main Branch, Receipt Templates)
    await InitialSeed(db).run();

    // 4) Core services registration
    sl.registerLazySingleton<StorageService>(() => StorageService());
    sl.registerLazySingleton<BarcodeService>(() => BarcodeService());
    sl.registerLazySingleton<ScannerService>(() => ScannerService());

    // 5) Print Management Subsystem (PrintManager + Resolvers + Repositories)
    // Dynamic Flow: UI Action -> PrintManager -> Assignment Resolver -> Template + Printer
    //               -> PDF Renderer -> Hardware Adapter -> Physical Printer.
    sl.registerLazySingleton<PdfFontProvider>(() => PdfFontProvider());
    sl.registerLazySingleton<PrinterAdapter>(
      () => const PrintingPackageAdapter(),
    );
    sl.registerLazySingleton<PrinterProfilesRepository>(
      () => PrinterProfilesRepository(db),
    );
    sl.registerLazySingleton<PrintTemplatesRepository>(
      () => PrintTemplatesRepository(db),
    );
    sl.registerLazySingleton<PrintAssignmentsRepository>(
      () => PrintAssignmentsRepository(db),
    );
    sl.registerLazySingleton<TemplateResolver>(
      () => TemplateResolver(sl<PrintTemplatesRepository>()),
    );
    sl.registerLazySingleton<PrinterResolver>(
      () => PrinterResolver(
        sl<PrinterProfilesRepository>(),
        sl<PrinterAdapter>(),
      ),
    );
    sl.registerLazySingleton<PrintManager>(
      () => PrintManager(
        assignments: sl<PrintAssignmentsRepository>(),
        templateResolver: sl<TemplateResolver>(),
        printerResolver: sl<PrinterResolver>(),
        fonts: sl<PdfFontProvider>(),
        adapter: sl<PrinterAdapter>(),
        logger: logger,
      ),
    );

    // 6) Administrative & Background system services
    sl.registerLazySingleton<BackupService>(() => BackupService(db));
    sl.registerLazySingleton<NotificationService>(
      () => NotificationService(db),
    );

    logger.i('Devixa ERP initialized successfully.');
  }
}

