import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Local filesystem storage and system directories path resolver service.
class StorageService {
  /// Returns target system application documents folder path.
  Future<String> get appDocumentsPath async {
    if (kIsWeb) return 'web_storage';
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  /// Returns system database backups storage directory path.
  Future<String> get backupsPath async {
    final base = await appDocumentsPath;
    return '$base/devixa_erp_system/backups';
  }
}

