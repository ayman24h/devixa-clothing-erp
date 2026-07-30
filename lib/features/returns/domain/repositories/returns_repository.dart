import '../../../../core/utils/result.dart';
import '../entities/return_entity.dart';

abstract class ReturnsRepository {
  Future<Result<List<ReturnListEntry>>> getReturns({
    String? search,
    String? status,
  });

  Future<Result<ReturnDetails>> getDetails(int id);

  Future<Result<List<InvoiceItemForReturn>>> getInvoiceItemsForReturn(
      int invoiceId);

  Future<Result<List<InvoiceSearchEntry>>> searchInvoices(String query);

  Future<Result<int>> createReturn(ReturnCreateInput input);

  Future<Result<bool>> approveReturn(int id, {int? approvedBy});

  Future<Result<bool>> rejectReturn(int id);
}
