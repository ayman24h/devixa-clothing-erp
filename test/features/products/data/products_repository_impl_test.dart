import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart' hide Product;
import 'package:devixa_erp_system/features/products/data/repository_impl/products_repository_impl.dart';
import 'package:devixa_erp_system/features/products/domain/entities/product.dart';
import '../../../helpers/test_database.dart';

void main() {
  group('ProductsRepositoryImpl Tests', () {
    late AppDatabase db;
    late ProductsRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = ProductsRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('addProduct and getProduct', () async {
      final product = Product(
        code: 'PROD-REPO-001',
        name: 'Dell XPS 15',
        purchasePrice: 1500.0,
        cashPrice: 1800.0,
      );

      final result = await repo.addProduct(product);
      expect(result, isA<Success<int>>());
      final id = (result as Success<int>).data;
      expect(id, greaterThan(0));

      final getResult = await repo.getProduct(id);
      expect(getResult, isA<Success<Product>>());
      final fetched = (getResult as Success<Product>).data;
      expect(fetched.name, equals('Dell XPS 15'));
    });

    test('updateProduct should modify product details', () async {
      final addResult = await repo.addProduct(
        Product(
          code: 'PROD-REPO-002',
          name: 'Lenovo ThinkPad',
          purchasePrice: 1200.0,
          cashPrice: 1400.0,
        ),
      );

      final id = (addResult as Success<int>).data;

      final updateResult = await repo.updateProduct(
        Product(
          id: id,
          code: 'PROD-REPO-002',
          name: 'Lenovo ThinkPad X1 Carbon',
          purchasePrice: 1200.0,
          cashPrice: 1450.0,
        ),
      );

      expect(updateResult, isA<Success<bool>>());

      final getResult = await repo.getProduct(id);
      final updated = (getResult as Success<Product>).data;
      expect(updated.name, equals('Lenovo ThinkPad X1 Carbon'));
      expect(updated.cashPrice, equals(1450.0));
    });

    test('archiveProduct should mark status as archived', () async {
      final addResult = await repo.addProduct(
        Product(
          code: 'PROD-REPO-003',
          name: 'Legacy PC',
          purchasePrice: 300.0,
          cashPrice: 400.0,
        ),
      );

      final id = (addResult as Success<int>).data;
      final arcResult = await repo.archiveProduct(id);
      expect(arcResult, isA<Success<bool>>());
    });
  });
}
