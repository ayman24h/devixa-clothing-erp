import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/enums/enums.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/serials_dao.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import '../../helpers/test_database.dart';

void main() {
  group('SerialsDao Tests', () {
    late AppDatabase db;
    late SerialsDao serialsDao;

    setUp(() {
      db = createTestDatabase();
      serialsDao = db.serialsDao;
    });

    tearDown(() async {
      await db.close();
    });

    test('add serial and query by serial / barcode', () async {
      final productId = await insertTestProduct(db);

      final id = await serialsDao.add(
        ProductSerialsCompanion.insert(
          productId: productId,
          serialNumber: 'SN-9999-XXXX',
          barcode: 'BC-9999-XXXX',
        ),
      );

      expect(id, greaterThan(0));

      final bySerial = await serialsDao.findBySerial('SN-9999-XXXX');
      expect(bySerial, isNotNull);
      expect(bySerial?.productId, equals(productId));

      final byBarcode = await serialsDao.findByBarcode('BC-9999-XXXX');
      expect(byBarcode, isNotNull);
      expect(byBarcode?.id, equals(id));
    });

    test('updateStatus should modify status field', () async {
      final productId = await insertTestProduct(db);

      final id = await serialsDao.add(
        ProductSerialsCompanion.insert(
          productId: productId,
          serialNumber: 'SN-STATUS-TEST',
          barcode: 'BC-STATUS-TEST',
        ),
      );

      final updated = await serialsDao.updateStatus(id, SerialStatus.sold);
      expect(updated, isTrue);

      final serial = await serialsDao.findById(id);
      expect(serial?.status, equals(SerialStatus.sold.value));
    });
  });
}
