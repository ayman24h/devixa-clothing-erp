import 'package:drift/drift.dart';

/// Stub function for platform database connection resolution.
QueryExecutor openConnection() {
  throw UnsupportedError(
    'Cannot create database connection on unsupported platform.',
  );
}
