import 'package:path_provider/path_provider.dart';

/// خدمة المسارات و التخزين المحلي.
class StorageService {
  Future<String> get appDocumentsPath async {
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  Future<String> get backupsPath async {
    final base = await appDocumentsPath;
    return '$base/devixa_erp_system/backups';
  }
}
