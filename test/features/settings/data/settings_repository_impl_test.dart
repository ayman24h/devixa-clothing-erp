import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/features/settings/data/repository_impl/settings_repository_impl.dart';
import 'package:devixa_erp_system/features/settings/domain/entities/app_settings_entity.dart';
import '../../../helpers/test_database.dart';

void main() {
  group('SettingsRepositoryImpl Tests', () {
    late AppDatabase db;
    late SettingsRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = SettingsRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('getSettings should return AppSettingsEntity', () async {
      final result = await repo.getSettings();
      expect(result, isA<Success<AppSettingsEntity?>>());
    });
  });
}
