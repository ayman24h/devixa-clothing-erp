import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/products_dao.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import '../../helpers/test_database.dart';

void main() {
  group('ProductsDao Tests', () {
    late AppDatabase db;
    late ProductsDao productsDao;

    setUp(() {
      db = createTestDatabase();
      productsDao = db.productsDao;
    });

    tearDown(() async {
      await db.close();
    });

    test('add product and findById / findByCode', () async {
      final id = await productsDao.add(
        ProductsCompanion.insert(
          code: 'PROD-100',
          name: 'iPhone 15 Pro',
          purchasePrice: const Value(1000.0),
          cashPrice: const Value(1200.0),
        ),
      );

      expect(id, greaterThan(0));

      final byId = await productsDao.findById(id);
      expect(byId, isNotNull);
      expect(byId?.name, equals('iPhone 15 Pro'));

      final byCode = await productsDao.findByCode('PROD-100');
      expect(byCode, isNotNull);
      expect(byCode?.id, equals(id));
    });

    test('updateFields should update price and name', () async {
      final id = await productsDao.add(
        ProductsCompanion.insert(
          code: 'PROD-200',
          name: 'Samsung Galaxy S24',
          purchasePrice: const Value(800.0),
          cashPrice: const Value(1000.0),
        ),
      );

      await productsDao.updateFields(
        id,
        const ProductsCompanion(
          cashPrice: Value(950.0),
          name: Value('Samsung Galaxy S24 Ultra'),
        ),
      );

      final updated = await productsDao.findById(id);
      expect(updated?.cashPrice, equals(950.0));
      expect(updated?.name, equals('Samsung Galaxy S24 Ultra'));
    });

    test('archive product should change status to archived', () async {
      final id = await productsDao.add(
        ProductsCompanion.insert(
          code: 'PROD-300',
          name: 'Old Model Phone',
          purchasePrice: const Value(500.0),
          cashPrice: const Value(600.0),
        ),
      );

      await productsDao.archive(id);

      final product = await productsDao.findById(id);
      expect(product?.status, equals('inactive'));
    });
  });
}
