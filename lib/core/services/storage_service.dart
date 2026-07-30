import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// خدمة المسارات والتخزين المحلي.
class StorageService {
  Future<String> get appDocumentsPath async {
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  Future<String> get backupsPath async {
    final base = await appDocumentsPath;
    return p.join(base, 'Devixa_ERP_System', 'backups');
  }
}

