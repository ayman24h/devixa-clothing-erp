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

/// حاوية حقن التبعيات العامة.
final GetIt sl = GetIt.instance;

/// مسؤول عن تهيئة كل البنية التحتية قبل تشغيل الواجهة.
class AppInitializer {
  AppInitializer._();

  static Future<void> init() async {
    final logger = Logger();
    sl.registerSingleton<Logger>(logger);

    // 1) التحقق من إكمال الإعداد الأولي — إذا لم يكتمل، احذف قاعدة البيانات القديمة
    //    لضمان بداية نظيفة عند أول تشغيل بعد التحديث.
    final isFirstRunCompleted = await FirstRunService.isFirstRunCompleted();
    if (!isFirstRunCompleted) {
      final dir = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(dir.path, DbConstants.databaseName));
      if (await dbFile.exists()) {
        await dbFile.delete();
        logger.i('Old database deleted — starting fresh setup.');
      }
    }

    // 2) قاعدة البيانات (Drift / SQLite)
    final db = AppDatabase();
    sl.registerSingleton<AppDatabase>(db);

    // 3) البيانات الأولية (أدوار، صلاحيات، فرع رئيسي، قوالب الطباعة)
    await InitialSeed(db).run();

    // 3) الخدمات الأساسية
    sl.registerLazySingleton<StorageService>(() => StorageService());
    sl.registerLazySingleton<BarcodeService>(() => BarcodeService());
    sl.registerLazySingleton<ScannerService>(() => ScannerService());

    // 3b) نظام إدارة الطباعة (Print Manager + Resolvers + Repositories)
    //     التدفّق: Screen → PrintManager → Assignment → Template + Printer
    //     → Renderer → Adapter → طابعة فيزيائية.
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

    sl.registerLazySingleton<BackupService>(() => BackupService(db));
    sl.registerLazySingleton<NotificationService>(
      () => NotificationService(db),
    );

    logger.i('AM Tech ERP initialized successfully.');
  }
}
