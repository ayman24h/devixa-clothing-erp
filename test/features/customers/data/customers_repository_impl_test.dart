import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/utils/result.dart';
import 'package:devixa_erp_system/database/app_database.dart' hide Customer;
import 'package:devixa_erp_system/features/customers/data/repository_impl/customers_repository_impl.dart';
import 'package:devixa_erp_system/features/customers/domain/entities/customer.dart';
import '../../../helpers/test_database.dart';

void main() {
  group('CustomersRepositoryImpl Tests', () {
    late AppDatabase db;
    late CustomersRepositoryImpl repo;

    setUp(() {
      db = createTestDatabase();
      repo = CustomersRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('addCustomer should insert customer and return Success with ID', () async {
      final customer = Customer(
        code: 'CUST-REPO-001',
        fullName: 'Mahmoud Ali',
        phone: '01011111111',
      );

      final result = await repo.addCustomer(customer);
      expect(result, isA<Success<int>>());
      final id = (result as Success<int>).data;
      expect(id, greaterThan(0));

      final getResult = await repo.getCustomer(id);
      expect(getResult, isA<Success<Customer>>());
      final fetched = (getResult as Success<Customer>).data;
      expect(fetched.fullName, equals('Mahmoud Ali'));
    });

    test('getCustomers should return list of customer entries', () async {
      await repo.addCustomer(
        Customer(
          code: 'CUST-REPO-002',
          fullName: 'Tamer Hosny',
          phone: '01022222222',
        ),
      );

      final result = await repo.getCustomers();
      expect(result, isA<Success<List<CustomerListEntry>>>());
      final list = (result as Success<List<CustomerListEntry>>).data;
      expect(list.length, greaterThanOrEqualTo(1));
    });

    test('archiveCustomer should archive customer record', () async {
      final addResult = await repo.addCustomer(
        Customer(
          code: 'CUST-REPO-003',
          fullName: 'Archive Me',
          phone: '01033333333',
        ),
      );

      final id = (addResult as Success<int>).data;
      final delResult = await repo.archiveCustomer(id);
      expect(delResult, isA<Success<bool>>());
      expect((delResult as Success<bool>).data, isTrue);
    });
  });
}
