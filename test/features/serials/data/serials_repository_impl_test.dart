import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/enums/enums.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/features/serials/data/repository_impl/serials_repository_impl.dart';
import 'package:devixa_erp_system/features/serials/domain/entities/serial.dart';
import '../../../helpers/test_database.dart';

void main() {
  group('SerialsRepositoryImpl Tests', () {
    late AppDatabase db;
    late SerialsRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = SerialsRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('getSerials should return list of serial entries', () async {
      final productId = await insertTestProduct(db);
      await insertTestSerial(db, productId, serialNumber: 'SN-TEST-100');

      final result = await repo.getSerials();
      expect(result, isA<Success<List<SerialEntry>>>());
      final list = (result as Success<List<SerialEntry>>).data;
      expect(list.length, greaterThanOrEqualTo(1));
    });

    test('generate should create serials in bulk', () async {
      final productId = await insertTestProduct(db);

      final result = await repo.generate(
        productId: productId,
        quantity: 3,
        prefix: 'BULK',
      );

      expect(result, isA<Success<List<String>>>());
      final generated = (result as Success<List<String>>).data;
      expect(generated.length, equals(3));
      expect(generated.first.startsWith('BULK'), isTrue);
    });

    test('generate should return Error when quantity is invalid', () async {
      final productId = await insertTestProduct(db);

      final result = await repo.generate(
        productId: productId,
        quantity: 0,
        prefix: 'BULK',
      );

      expect(result, isA<Error<List<String>>>());
    });

    test('serialExists should return true if serial is found', () async {
      final productId = await insertTestProduct(db);
      await insertTestSerial(db, productId, serialNumber: 'SN-CHECK-001');

      final exists = await repo.serialExists('SN-CHECK-001');
      expect(exists, isTrue);

      final notExists = await repo.serialExists('SN-NONEXISTENT');
      expect(notExists, isFalse);
    });

    test('changeStatus should update serial status', () async {
      final productId = await insertTestProduct(db);
      final serialId = await insertTestSerial(db, productId);

      final result = await repo.changeStatus(serialId, SerialStatus.sold);
      expect(result, isA<Success<bool>>());
      expect((result as Success<bool>).data, isTrue);
    });
  });
}
