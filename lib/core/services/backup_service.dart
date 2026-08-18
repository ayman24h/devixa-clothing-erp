import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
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

    if (kIsWeb) return value;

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
  Future<dynamic> createBackup(
    String backupNameOrPath, {
    String? backupBasePath,
    int? userId,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Database backup file creation is not supported on Web.',
      );
    }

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
    final result = await source.copy(target.path);

    try {
      final size = await target.length();
      final backupName = p.basename(targetPath);
      await _db.settingsDao.addBackup(
        BackupsCompanion(
          name: Value(backupName),
          path: Value(target.path),
          size: Value(size),
          createdBy: Value(userId),
          createdAt: Value(DateTime.now()),
          status: const Value('completed'),
        ),
      );
    } catch (_) {}

    return result;
  }

  /// Automatically performs a backup if enabled in system settings.
  Future<void> performAutoBackup({int? userId}) async {
    try {
      final settings = await _db.settingsDao.getSettings();
      if (settings != null && settings.autoBackup) {
        final now = DateTime.now();
        final timestamp =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}-${now.minute.toString().padLeft(2, '0')}';
        final backupName = 'auto_backup_$timestamp.sqlite';
        await createBackup(
          backupName,
          backupBasePath: settings.backupPath,
          userId: userId,
        );
      }
    } catch (_) {}
  }

  /// Restores a backup file over the active database file.
  Future<void> restoreBackup(String backupPath) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Database restoration from file is not supported on Web.',
      );
    }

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

  Timer? _schedulerTimer;

  /// Starts a periodic background scheduler that checks and triggers automatic backups.
  void startScheduler({Duration interval = const Duration(hours: 4)}) {
    _schedulerTimer?.cancel();
    // Run an initial check shortly after startup
    Future.delayed(const Duration(seconds: 15), () => performAutoBackup());
    _schedulerTimer = Timer.periodic(interval, (_) {
      performAutoBackup();
    });
  }

  /// Stops the active backup scheduler timer.
  void stopScheduler() {
    _schedulerTimer?.cancel();
    _schedulerTimer = null;
  }
}
