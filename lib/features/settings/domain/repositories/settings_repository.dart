import '../../../../core/utils/result.dart';
import '../entities/settings_entities.dart';

abstract class SettingsRepository {
  // ---- AppSettings ----
  Future<Result<AppSettingsEntity?>> getSettings();
  Future<Result<bool>> updateSettings(AppSettingsEntity settings);

  // ---- PrintTemplates ----
  Future<Result<List<PrintTemplateEntity>>> getPrintTemplates();
  Future<Result<PrintTemplateEntity?>> getDefaultPrintTemplate(
      String documentType);
  Future<Result<int>> addPrintTemplate(PrintTemplateEntity template);
  Future<Result<bool>> updatePrintTemplate(PrintTemplateEntity template);
  Future<Result<bool>> deletePrintTemplate(int id);
  Future<Result<bool>> setDefaultPrintTemplate(int id, String documentType);

  // ---- BarcodeTemplates ----
  Future<Result<List<BarcodeTemplateEntity>>> getBarcodeTemplates();
  Future<Result<List<BarcodeTemplateEntity>>> getBarcodeTemplatesForPrint(
      int printTemplateId);
  Future<Result<int>> addBarcodeTemplate(BarcodeTemplateEntity template);
  Future<Result<bool>> updateBarcodeTemplate(BarcodeTemplateEntity template);
  Future<Result<bool>> deleteBarcodeTemplate(int id);

  // ---- Backups ----
  Future<Result<List<BackupEntity>>> getBackups();
  Future<Result<int>> addBackup(BackupEntity backup);
  Future<Result<bool>> deleteBackup(int id);
}
