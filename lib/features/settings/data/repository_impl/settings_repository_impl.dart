import 'package:devixa_erp_system/database/daos/settings_dao.dart'
    as db
    show SettingsDao;
import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/settings_entities.dart';
import '../../domain/repositories/settings_repository.dart';

/// Implementation of [SettingsRepository] connecting settings domain models to Drift [SettingsDao].
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._db);
  final db.AppDatabase _db;

  db.SettingsDao get _dao => _db.settingsDao;

  // ---- AppSettings ----

  @override
  Future<Result<AppSettingsEntity?>> getSettings() async {
    try {
      final row = await _dao.getOrCreateSettings();
      if (row == null) return const Success(null);
      return Success(_toSettingsEntity(row));
    } catch (e) {
      return Error(DatabaseFailure('Failed to load application settings: $e'));
    }
  }

  @override
  Future<Result<bool>> updateSettings(AppSettingsEntity settings) async {
    try {
      final existing = await _dao.getOrCreateSettings();
      if (existing == null) {
        // If settings record doesn't exist, insert new record
        await _dao.insertSettings(
          AppSettingsCompanion.insert(
            companyName: Value(settings.companyName),
            logo: Value(settings.logo),
            phone: Value(settings.phone),
            address: Value(settings.address),
            commercialRegister: Value(settings.commercialRegister),
            currency: Value(settings.currency),
            theme: Value(settings.theme),
            backupPath: Value(settings.backupPath),
            autoBackup: Value(settings.autoBackup),
            language: Value(settings.language),
          ),
        );
      } else {
        await _dao.updateSettings(
          AppSettingsCompanion(
            companyName: Value(settings.companyName),
            logo: Value(settings.logo),
            phone: Value(settings.phone),
            address: Value(settings.address),
            commercialRegister: Value(settings.commercialRegister),
            currency: Value(settings.currency),
            theme: Value(settings.theme),
            backupPath: Value(settings.backupPath),
            autoBackup: Value(settings.autoBackup),
            language: Value(settings.language),
          ),
        );
      }
      return const Success(true);
    } catch (e) {
      return Error(
        DatabaseFailure('Failed to update application settings: $e'),
      );
    }
  }

  // ---- PrintTemplates ----

  @override
  Future<Result<List<PrintTemplateEntity>>> getPrintTemplates() async {
    try {
      final rows = await _dao.allPrintTemplates();
      return Success(rows.map(_toPrintTemplateEntity).toList());
    } catch (e) {
      return Error(DatabaseFailure('Failed to load print templates: $e'));
    }
  }

  @override
  Future<Result<PrintTemplateEntity?>> getDefaultPrintTemplate(
    String documentType,
  ) async {
    try {
      final row = await _dao.defaultPrintTemplate(documentType);
      return Success(row == null ? null : _toPrintTemplateEntity(row));
    } catch (e) {
      return Error(DatabaseFailure('Failed to load default template: $e'));
    }
  }

  @override
  Future<Result<int>> addPrintTemplate(PrintTemplateEntity template) async {
    try {
      final id = await _dao.addPrintTemplate(
        PrintTemplatesCompanion.insert(
          name: template.name,
          templateKey: template.templateKey,
          documentType: template.documentType,
          paperSize: Value(template.paperSize),
          customWidth: Value(template.customWidth),
          customHeight: Value(template.customHeight),
          margin: Value(template.margin),
          isActive: Value(template.isActive),
          isDefault: Value(template.isDefault),
          settings: Value(template.settings),
          createdBy: Value(template.createdBy),
        ),
      );
      return Success(id);
    } catch (e) {
      return Error(DatabaseFailure('Failed to add print template: $e'));
    }
  }

  @override
  Future<Result<bool>> updatePrintTemplate(PrintTemplateEntity template) async {
    try {
      if (template.id == null) {
        return const Error(
          ValidationFailure('Template ID is required for update'),
        );
      }
      await _dao.updatePrintTemplate(
        template.id!,
        PrintTemplatesCompanion(
          name: Value(template.name),
          templateKey: Value(template.templateKey),
          documentType: Value(template.documentType),
          paperSize: Value(template.paperSize),
          customWidth: Value(template.customWidth),
          customHeight: Value(template.customHeight),
          margin: Value(template.margin),
          isActive: Value(template.isActive),
          isDefault: Value(template.isDefault),
          settings: Value(template.settings),
          updatedBy: Value(template.updatedBy),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to update print template: $e'));
    }
  }

  @override
  Future<Result<bool>> deletePrintTemplate(int id) async {
    try {
      await _dao.deletePrintTemplate(id);
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to delete print template: $e'));
    }
  }

  @override
  Future<Result<bool>> setDefaultPrintTemplate(
    int id,
    String documentType,
  ) async {
    try {
      await _dao.setDefaultPrintTemplate(id, documentType);
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to set default print template: $e'));
    }
  }

  // ---- BarcodeTemplates ----

  @override
  Future<Result<List<BarcodeTemplateEntity>>> getBarcodeTemplates() async {
    try {
      final rows = await _dao.allBarcodeTemplates();
      return Success(rows.map(_toBarcodeTemplateEntity).toList());
    } catch (e) {
      return Error(DatabaseFailure('Failed to load barcode templates: $e'));
    }
  }

  @override
  Future<Result<List<BarcodeTemplateEntity>>> getBarcodeTemplatesForPrint(
    int printTemplateId,
  ) async {
    try {
      final rows = await _dao.barcodeTemplatesForPrint(printTemplateId);
      return Success(rows.map(_toBarcodeTemplateEntity).toList());
    } catch (e) {
      return Error(DatabaseFailure('Failed to load barcode template: $e'));
    }
  }

  @override
  Future<Result<int>> addBarcodeTemplate(BarcodeTemplateEntity template) async {
    try {
      final id = await _dao.addBarcodeTemplate(
        BarcodeTemplatesCompanion.insert(
          printTemplateId: template.printTemplateId,
          name: template.name,
          width: template.width,
          height: template.height,
          barcodeType: Value(template.barcodeType),
          fontSize: Value(template.fontSize),
          margin: Value(template.margin),
          showProductName: Value(template.showProductName),
          showBarcodeNumber: Value(template.showBarcodeNumber),
          showPrice: Value(template.showPrice),
          isActive: Value(template.isActive),
          createdBy: Value(template.createdBy),
        ),
      );
      return Success(id);
    } catch (e) {
      return Error(DatabaseFailure('Failed to add barcode template: $e'));
    }
  }

  @override
  Future<Result<bool>> updateBarcodeTemplate(
    BarcodeTemplateEntity template,
  ) async {
    try {
      if (template.id == null) {
        return const Error(
          ValidationFailure('Barcode template ID required for update'),
        );
      }
      await _dao.updateBarcodeTemplate(
        template.id!,
        BarcodeTemplatesCompanion(
          name: Value(template.name),
          width: Value(template.width),
          height: Value(template.height),
          barcodeType: Value(template.barcodeType),
          fontSize: Value(template.fontSize),
          margin: Value(template.margin),
          showProductName: Value(template.showProductName),
          showBarcodeNumber: Value(template.showBarcodeNumber),
          showPrice: Value(template.showPrice),
          isActive: Value(template.isActive),
          updatedBy: Value(template.updatedBy),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to update barcode template: $e'));
    }
  }

  @override
  Future<Result<bool>> deleteBarcodeTemplate(int id) async {
    try {
      await _dao.deleteBarcodeTemplate(id);
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to delete barcode template: $e'));
    }
  }

  // ---- Backups ----

  @override
  Future<Result<List<BackupEntity>>> getBackups() async {
    try {
      final rows = await _dao.allBackups();
      return Success(rows.map(_toBackupEntity).toList());
    } catch (e) {
      return Error(DatabaseFailure('Failed to load backup logs: $e'));
    }
  }

  @override
  Future<Result<int>> addBackup(BackupEntity backup) async {
    try {
      final id = await _dao.addBackup(
        BackupsCompanion.insert(
          name: backup.name,
          path: backup.path,
          size: Value(backup.size),
          createdBy: Value(backup.createdBy),
          status: Value(backup.status),
        ),
      );
      return Success(id);
    } catch (e) {
      return Error(DatabaseFailure('Failed to log backup entry: $e'));
    }
  }

  @override
  Future<Result<bool>> deleteBackup(int id) async {
    try {
      await _dao.deleteBackup(id);
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to delete backup entry: $e'));
    }
  }

  // ---- Mappers ----

  AppSettingsEntity _toSettingsEntity(db.AppSetting row) {
    return AppSettingsEntity(
      id: row.id,
      companyName: AppConstants.companyDisplayName(row.companyName),
      logo: row.logo,
      phone: row.phone,
      address: row.address,
      commercialRegister: row.commercialRegister,
      currency: row.currency,
      theme: row.theme,
      backupPath: row.backupPath,
      autoBackup: row.autoBackup,
      language: row.language,
    );
  }

  PrintTemplateEntity _toPrintTemplateEntity(db.PrintTemplate row) {
    return PrintTemplateEntity(
      id: row.id,
      name: row.name,
      templateKey: row.templateKey,
      documentType: row.documentType,
      paperSize: row.paperSize,
      customWidth: row.customWidth,
      customHeight: row.customHeight,
      margin: row.margin,
      isActive: row.isActive,
      isDefault: row.isDefault,
      settings: row.settings,
      createdBy: row.createdBy,
      updatedBy: row.updatedBy,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  BarcodeTemplateEntity _toBarcodeTemplateEntity(db.BarcodeTemplate row) {
    return BarcodeTemplateEntity(
      id: row.id,
      printTemplateId: row.printTemplateId,
      name: row.name,
      width: row.width,
      height: row.height,
      barcodeType: row.barcodeType,
      fontSize: row.fontSize,
      margin: row.margin,
      showProductName: row.showProductName,
      showBarcodeNumber: row.showBarcodeNumber,
      showPrice: row.showPrice,
      isActive: row.isActive,
      createdBy: row.createdBy,
      updatedBy: row.updatedBy,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  BackupEntity _toBackupEntity(db.Backup row) {
    return BackupEntity(
      id: row.id,
      name: row.name,
      path: row.path,
      size: row.size,
      createdBy: row.createdBy,
      createdAt: row.createdAt,
      status: row.status,
    );
  }
}

// ---- Mappers ----

AppSettingsEntity _toSettingsEntity(db.AppSetting row) {
  return AppSettingsEntity(
    id: row.id,
    companyName: AppConstants.companyDisplayName(row.companyName),
    logo: row.logo,
    phone: row.phone,
    address: row.address,
    commercialRegister: row.commercialRegister,
    currency: row.currency,
    theme: row.theme,
    backupPath: row.backupPath,
    autoBackup: row.autoBackup,
    language: row.language,
  );
}

PrintTemplateEntity _toPrintTemplateEntity(db.PrintTemplate row) {
  return PrintTemplateEntity(
    id: row.id,
    name: row.name,
    templateKey: row.templateKey,
    documentType: row.documentType,
    paperSize: row.paperSize,
    customWidth: row.customWidth,
    customHeight: row.customHeight,
    margin: row.margin,
    isActive: row.isActive,
    isDefault: row.isDefault,
    settings: row.settings,
    createdBy: row.createdBy,
    updatedBy: row.updatedBy,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

BarcodeTemplateEntity _toBarcodeTemplateEntity(db.BarcodeTemplate row) {
  return BarcodeTemplateEntity(
    id: row.id,
    printTemplateId: row.printTemplateId,
    name: row.name,
    width: row.width,
    height: row.height,
    barcodeType: row.barcodeType,
    fontSize: row.fontSize,
    margin: row.margin,
    showProductName: row.showProductName,
    showBarcodeNumber: row.showBarcodeNumber,
    showPrice: row.showPrice,
    isActive: row.isActive,
    createdBy: row.createdBy,
    updatedBy: row.updatedBy,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

BackupEntity _toBackupEntity(db.Backup row) {
  return BackupEntity(
    id: row.id,
    name: row.name,
    path: row.path,
    size: row.size,
    createdBy: row.createdBy,
    createdAt: row.createdAt,
    status: row.status,
  );
}
