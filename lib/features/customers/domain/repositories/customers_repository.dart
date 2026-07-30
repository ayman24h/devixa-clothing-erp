import '../../../../core/utils/result.dart';
import '../entities/customer.dart';

abstract class CustomersRepository {
  Future<Result<List<CustomerListEntry>>> getCustomers({
    String? search,
    String? status,
    bool onlyOverdue = false,
  });

  Future<Result<Customer>> getCustomer(int id);
  Future<Result<CustomerProfile>> getProfile(int id);
  Future<String> nextCode();
  Future<Result<int>> addCustomer(Customer draft);
  Future<Result<bool>> updateCustomer(Customer customer);
  Future<Result<bool>> archiveCustomer(int id);
}
