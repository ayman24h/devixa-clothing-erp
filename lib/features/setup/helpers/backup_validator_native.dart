import 'dart:io';

import 'package:drift/native.dart';

import '../../../database/app_database.dart';

/// Native backup file validator for Desktop / Mobile platforms.
Future<bool> validateBackupFile(String path) async {
  try {
    final file = File(path);
    if (!await file.exists()) return false;

    final size = await file.length();
    if (size < 100) return false;

    final executor = NativeDatabase(file);
    final db = AppDatabase.forTesting(executor);
    try {
      final result = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('invoices', 'products', 'users')",
          )
          .get();
      if (result.isEmpty) return false;

      await db.settingsDao.getSettings();
      return true;
    } finally {
      await db.close();
    }
  } catch (_) {
    return false;
  }
}
