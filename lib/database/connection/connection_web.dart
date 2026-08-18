import 'package:drift/drift.dart';
import 'package:drift/web.dart';

import '../../core/constants/db_constants.dart';

/// Opens IndexedDB WebDatabase connection for Flutter Web platform.
QueryExecutor openConnection() {
  return LazyDatabase(() async {
    return WebDatabase.withStorage(
      DriftWebStorage.indexedDb(DbConstants.databaseName),
    );
  });
}
