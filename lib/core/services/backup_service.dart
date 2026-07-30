import 'dart:io';

import 'package:path/path.dart' as p;

import '../../database/app_database.dart';
import 'storage_service.dart';

/// خدمة النسخ الاحتياطي و الاستعادة لقاعدة بيانات SQLite.
class BackupService {
  BackupService(this._db);
  final AppDatabase _db;

  static Future<String> resolveBackupPath(
    String backupNameOrPath, {
    String? baseDirectory,
  }) async {
    final value = backupNameOrPath.trim();
    if (value.isEmpty) {
      throw ArgumentError('اسم النسخة الاحتياطية مطلوب');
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

  /// إنشاء نسخة احتياطية بنسخ ملف قاعدة البيانات.
  Future<File> createBackup(
    String backupNameOrPath, {
    String? backupBasePath,
  }) async {
    final source = File(await _db.databaseFilePath);
    if (!await source.exists()) {
      throw FileSystemException('ملف قاعدة البيانات غير موجود', source.path);
    }

    final targetPath = await resolveBackupPath(
      backupNameOrPath,
      baseDirectory: backupBasePath,
    );
    final target = File(targetPath);
    await target.parent.create(recursive: true);
    return source.copy(target.path);
  }

  /// استعادة نسخة احتياطية.
  Future<void> restoreBackup(String backupPath) async {
    final source = File(backupPath);
    if (!await source.exists()) {
      throw FileSystemException('ملف النسخة الاحتياطية غير موجود', source.path);
    }

    // لإجراء استعادة آمنة على Windows وأنظمة الملفات الأخرى، نغلق الاتصال أولاً
    // حتى نتمكن من حذف/استبدال ملف قاعدة البيانات الموجود.
    try {
      await _db.close();
    } catch (_) {
      // تجاهل إن فشل الإغلاق — سنحاول المتابعة لكن قد تفشل عمليات النظام إذا كان الملف مقفلًا.
    }

    final target = File(await _db.databaseFilePath);
    await target.parent.create(recursive: true);
    if (await target.exists()) {
      // احذف الملف الهدف قبل النسخ لتجنب PathExistsException على Windows.
      await target.delete();
    }

    await source.copy(target.path);
  }
}
