import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/features/users/data/repository_impl/users_repository_impl.dart';
import 'package:devixa_erp_system/features/users/domain/entities/user_entity.dart';
import '../../../helpers/test_database.dart';

void main() {
  group('UsersRepositoryImpl Tests', () {
    late AppDatabase db;
    late UsersRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = UsersRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('getUsers should return list of users', () async {
      final result = await repo.getUsers();
      expect(result, isA<Success<List<UserEntity>>>());
      final list = (result as Success<List<UserEntity>>).data;
      expect(list, isNotNull);
    });
  });
}
