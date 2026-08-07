import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart' hide PurchaseInvoice;
import 'package:devixa_erp_system/features/purchases/data/repository_impl/purchases_repository_impl.dart';
import 'package:devixa_erp_system/features/purchases/domain/entities/purchase.dart';
import '../../../helpers/test_database.dart';

void main() {
  group('PurchasesRepositoryImpl Tests', () {
    late AppDatabase db;
    late PurchasesRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = PurchasesRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('nextInvoiceNumber should return invoice code', () async {
      final result = await repo.nextInvoiceNumber();
      expect(result, isA<Success<String>>());
      final code = (result as Success<String>).data;
      expect(code.startsWith('PUR-'), isTrue);
    });

    test('getPurchases should return list of invoices', () async {
      final result = await repo.getPurchases();
      expect(result, isA<Success<List<PurchaseInvoice>>>());
      final list = (result as Success<List<PurchaseInvoice>>).data;
      expect(list, isEmpty);
    });
  });
}
