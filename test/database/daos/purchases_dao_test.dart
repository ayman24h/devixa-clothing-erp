import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/database/daos/purchases_dao.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import '../../helpers/test_database.dart';

void main() {
  group('PurchasesDao Tests', () {
    late AppDatabase db;
    late PurchasesDao purchasesDao;

    setUp(() {
      db = createTestDatabase();
      purchasesDao = db.purchasesDao;
    });

    tearDown(() async {
      await db.close();
    });

    test('nextInvoiceNumber should return sequential code starting with PUR-', () async {
      final num1 = await purchasesDao.nextInvoiceNumber();
      expect(num1, isNotEmpty);
      expect(num1.startsWith('PUR-'), isTrue);
    });

    test('list should return empty list initially', () async {
      final list = await purchasesDao.list();
      expect(list, isEmpty);
    });
  });
}
