import 'dart:ffi';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/open.dart';

import '../../core/constants/db_constants.dart';

bool _sqliteInitialized = false;

void _ensureSqliteInitialized() {
  if (_sqliteInitialized) return;
  _sqliteInitialized = true;

  if (Platform.isWindows) {
    open.overrideFor(OperatingSystem.windows, () {
      // 1. Try local sqlite3.dll next to the executable
      final appDir = File(Platform.resolvedExecutable).parent.path;
      final localDll = File(p.join(appDir, 'sqlite3.dll'));
      if (localDll.existsSync()) {
        try {
          return DynamicLibrary.open(localDll.path);
        } catch (_) {}
      }

      // 2. Try standard sqlite3.dll in PATH / System
      try {
        return DynamicLibrary.open('sqlite3.dll');
      } catch (_) {}

      // 3. Fallback to Windows 10/11 built-in winsqlite3.dll
      return DynamicLibrary.open('winsqlite3.dll');
    });
  }
}

/// Opens native SQLite database connection for Desktop / Mobile platforms.
QueryExecutor openConnection() {
  _ensureSqliteInitialized();
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, DbConstants.databaseName));
    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        rawDb.execute('PRAGMA journal_mode = WAL;');
        rawDb.execute('PRAGMA synchronous = NORMAL;');
        rawDb.execute('PRAGMA temp_store = MEMORY;');
        rawDb.execute('PRAGMA cache_size = -64000;'); // 64MB cache
        rawDb.execute('PRAGMA foreign_keys = ON;');
      },
    );
  });
}

