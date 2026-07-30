import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:devixa_erp_system/core/services/backup_service.dart';

void main() {
  group('BackupService.resolveBackupPath', () {
    test(
      'joins relative backup paths with the configured backups folder',
      () async {
        final resolved = await BackupService.resolveBackupPath(
          'backup_20260101.sqlite',
          baseDirectory: r'C:\backups',
        );

        expect(resolved, p.join(r'C:\backups', 'backup_20260101.sqlite'));
      },
    );

    test('keeps absolute backup paths unchanged', () async {
      final resolved = await BackupService.resolveBackupPath(
        r'C:\custom\backup.sqlite',
        baseDirectory: r'C:\backups',
      );

      expect(resolved, r'C:\custom\backup.sqlite');
    });
  });
}
