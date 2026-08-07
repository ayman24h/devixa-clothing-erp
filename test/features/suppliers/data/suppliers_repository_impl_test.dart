import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart' hide Supplier;
import 'package:devixa_erp_system/features/suppliers/data/repository_impl/suppliers_repository_impl.dart';
import 'package:devixa_erp_system/features/suppliers/domain/entities/supplier.dart';
import 'package:devixa_erp_system/features/suppliers/domain/entities/supplier_list_entry.dart';
import '../../../helpers/test_database.dart';

void main() {
  group('SuppliersRepositoryImpl Tests', () {
    late AppDatabase db;
    late SuppliersRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = SuppliersRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('addSupplier and getSupplier', () async {
      final supplier = Supplier(
        code: 'SUP-REPO-001',
        name: 'Delta Distributing',
        phone: '01200000000',
      );

      final addResult = await repo.addSupplier(supplier);
      expect(addResult, isA<Success<int>>());
      final id = (addResult as Success<int>).data;
      expect(id, greaterThan(0));

      final getResult = await repo.getSupplier(id);
      expect(getResult, isA<Success<Supplier>>());
      final fetched = (getResult as Success<Supplier>).data;
      expect(fetched.name, equals('Delta Distributing'));
    });

    test('getSuppliers should return list of supplier entries', () async {
      await repo.addSupplier(
        Supplier(
          code: 'SUP-REPO-002',
          name: 'Omega Tech',
        ),
      );

      final result = await repo.getSuppliers();
      expect(result, isA<Success<List<SupplierListEntry>>>());
      final list = (result as Success<List<SupplierListEntry>>).data;
      expect(list.length, greaterThanOrEqualTo(1));
    });

    test('archiveSupplier should archive supplier record', () async {
      final addResult = await repo.addSupplier(
        Supplier(
          code: 'SUP-REPO-003',
          name: 'To Archive',
        ),
      );

      final id = (addResult as Success<int>).data;
      final arcResult = await repo.archiveSupplier(id);
      expect(arcResult, isA<Success<bool>>());
    });
  });
}
