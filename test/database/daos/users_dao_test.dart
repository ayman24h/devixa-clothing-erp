import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/users_dao.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import '../../helpers/test_database.dart';

void main() {
  group('UsersDao Tests', () {
    late AppDatabase db;
    late UsersDao usersDao;

    setUp(() {
      db = createTestDatabase();
      usersDao = db.usersDao;
    });

    tearDown(() async {
      await db.close();
    });

    test('createUser and findByUsername / findById', () async {
      final userId = await usersDao.createUser(
        UsersCompanion.insert(
          username: 'test_admin',
          passwordHash: 'hashed_password_123',
          fullName: 'Test Administrator',
        ),
      );

      expect(userId, greaterThan(0));

      final user = await usersDao.findByUsername('test_admin');
      expect(user, isNotNull);
      expect(user?.fullName, equals('Test Administrator'));

      final byId = await usersDao.findById(userId);
      expect(byId?.username, equals('test_admin'));
    });

    test('isDatabaseEmpty and activeUserCount', () async {
      expect(await usersDao.isDatabaseEmpty(), isTrue);

      await usersDao.createUser(
        UsersCompanion.insert(
          username: 'user_count_test',
          passwordHash: 'pass123',
          fullName: 'Active User',
        ),
      );

      expect(await usersDao.isDatabaseEmpty(), isFalse);
      expect(await usersDao.activeUserCount(), equals(1));
    });
  });
}
