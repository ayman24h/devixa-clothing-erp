import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/customers_dao.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import '../../helpers/test_database.dart';

void main() {
  group('CustomersDao Tests', () {
    late AppDatabase db;
    late CustomersDao customersDao;

    setUp(() {
      db = createTestDatabase();
      customersDao = db.customersDao;
    });

    tearDown(() async {
      await db.close();
    });

    test('add customer and findById', () async {
      final id = await customersDao.add(
        CustomersCompanion.insert(
          code: 'CUST-001',
          fullName: 'Ahmed Ali',
          phone: '01000000001',
        ),
      );

      expect(id, greaterThan(0));

      final customer = await customersDao.findById(id);
      expect(customer, isNotNull);
      expect(customer?.fullName, equals('Ahmed Ali'));
      expect(customer?.code, equals('CUST-001'));
    });

    test('updateFields should update customer fields', () async {
      final id = await customersDao.add(
        CustomersCompanion.insert(
          code: 'CUST-002',
          fullName: 'Mohamed Hassan',
          phone: '01000000002',
        ),
      );

      await customersDao.updateFields(
        id,
        const CustomersCompanion(
          fullName: Value('Mohamed Hassan Updated'),
          phone: Value('01099999999'),
        ),
      );

      final updated = await customersDao.findById(id);
      expect(updated?.fullName, equals('Mohamed Hassan Updated'));
      expect(updated?.phone, equals('01099999999'));
    });

    test('archive should mark customer as archived', () async {
      final id = await customersDao.add(
        CustomersCompanion.insert(
          code: 'CUST-003',
          fullName: 'To Be Archived',
          phone: '01000000003',
        ),
      );

      await customersDao.archive(id);

      final customer = await customersDao.findById(id);
      expect(customer?.status, equals('archived'));
    });
  });
}
