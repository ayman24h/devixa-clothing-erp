import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/suppliers_dao.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import '../../helpers/test_database.dart';

void main() {
  group('SuppliersDao Tests', () {
    late AppDatabase db;
    late SuppliersDao suppliersDao;

    setUp(() {
      db = createTestDatabase();
      suppliersDao = db.suppliersDao;
    });

    tearDown(() async {
      await db.close();
    });

    test('add supplier and findById', () async {
      final id = await suppliersDao.add(
        SuppliersCompanion.insert(
          code: 'SUP-001',
          name: 'Tech World Company',
          phone: Value('01111111111'),
        ),
      );

      expect(id, greaterThan(0));

      final supplier = await suppliersDao.findById(id);
      expect(supplier, isNotNull);
      expect(supplier?.name, equals('Tech World Company'));
      expect(supplier?.code, equals('SUP-001'));
    });

    test('updateFields should modify supplier information', () async {
      final id = await suppliersDao.add(
        SuppliersCompanion.insert(
          code: 'SUP-002',
          name: 'Global Electronics',
        ),
      );

      await suppliersDao.updateFields(
        id,
        const SuppliersCompanion(
          name: Value('Global Electronics LLC'),
          notes: Value('Main Supplier'),
        ),
      );

      final updated = await suppliersDao.findById(id);
      expect(updated?.name, equals('Global Electronics LLC'));
      expect(updated?.notes, equals('Main Supplier'));
    });

    test('archive should mark supplier as archived', () async {
      final id = await suppliersDao.add(
        SuppliersCompanion.insert(
          code: 'SUP-003',
          name: 'Temporary Supplier',
        ),
      );

      await suppliersDao.archive(id);

      final supplier = await suppliersDao.findById(id);
      expect(supplier?.status, equals('archived'));
    });
  });
}
