import 'dart:io';

import 'package:path/path.dart' as p;

import '../../database/app_database.dart';
import 'storage_service.dart';

/// SQLite database backup and restoration service.
class BackupService {
  BackupService(this._db);
  final AppDatabase _db;

  /// Resolves the absolute file path for a backup file, creating directories if needed.
  static Future<String> resolveBackupPath(
    String backupNameOrPath, {
    String? baseDirectory,
  }) async {
    final value = backupNameOrPath.trim();
    if (value.isEmpty) {
      throw ArgumentError('Backup name or path is required');
    }

    if (p.isAbsolute(value)) {
      return value;
    }

    final resolvedBase = (baseDirectory ?? '').trim();
    final directoryPath = resolvedBase.isNotEmpty
        ? resolvedBase
        : await StorageService().backupsPath;

    final directory = Directory(directoryPath);
    await directory.create(recursive: true);
    return p.join(directory.path, value);
  }

  /// Creates a complete copy of the active SQLite database file.
  Future<File> createBackup(
    String backupNameOrPath, {
    String? backupBasePath,
  }) async {
    final source = File(await _db.databaseFilePath);
    if (!await source.exists()) {
      throw FileSystemException('Database file does not exist', source.path);
    }

    final targetPath = await resolveBackupPath(
      backupNameOrPath,
      baseDirectory: backupBasePath,
    );
    final target = File(targetPath);
    await target.parent.create(recursive: true);
    return source.copy(target.path);
  }

  /// Restores a backup file over the active database file.
  Future<void> restoreBackup(String backupPath) async {
    final source = File(backupPath);
    if (!await source.exists()) {
      throw FileSystemException('Backup file does not exist', source.path);
    }

    // Safely close connection before overwriting on Windows platform
    try {
      await _db.close();
    } catch (_) {
      // Ignore if close fails; proceed with file copy attempt
    }

    final target = File(await _db.databaseFilePath);
    await target.parent.create(recursive: true);
    if (await target.exists()) {
      // Remove target file prior to overwrite to prevent file lock issues
      await target.delete();
    }

    await source.copy(target.path);
  }
}

