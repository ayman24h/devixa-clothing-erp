import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/features/invoices/data/repository_impl/invoices_repository_impl.dart';
import 'package:devixa_erp_system/features/invoices/domain/entities/invoice.dart';
import '../../../helpers/test_database.dart';

void main() {
  group('InvoicesRepositoryImpl Tests', () {
    late AppDatabase db;
    late InvoicesRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = InvoicesRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('getInvoices should return list of invoices', () async {
      final result = await repo.getInvoices();
      expect(result, isA<Success<List<InvoiceListEntry>>>());
      final list = (result as Success<List<InvoiceListEntry>>).data;
      expect(list, isEmpty);
    });
  });
}
