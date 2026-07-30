import '../../../../core/utils/result.dart';
import '../entities/supplier.dart';

abstract class SuppliersRepository {
  Future<Result<List<SupplierListEntry>>> getSuppliers({
    String? search,
    String? status,
  });
  Future<Result<Supplier>> getSupplier(int id);
  Future<Result<SupplierProfile>> getProfile(int id);
  Future<String> nextCode();
  Future<Result<int>> addSupplier(Supplier draft);
  Future<Result<bool>> updateSupplier(Supplier supplier);
  Future<Result<bool>> archiveSupplier(int id);
}
