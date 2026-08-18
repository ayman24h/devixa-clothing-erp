import '../../../../core/utils/result.dart';
import '../entities/invoice.dart';

abstract class InvoicesRepository {
  Future<Result<List<InvoiceListEntry>>> getInvoices(
      {String? search, String? type, String? status});
  Future<Result<InvoiceDetails>> getDetails(int id);
  Future<Result<bool>> updateHeader(
      {required int id, int? customerId, required double discount, String? notes});
  Future<Result<bool>> cancelInvoice(int id, {int? userId, int? branchId});
  Future<Result<String>> addPayment({
    required int invoiceId,
    required double amount,
    int? employeeId,
    int? branchId,
    String? notes,
  });
  Future<Result<List<InvoicePaymentEntry>>> getPayments(int invoiceId);
  Future<Map<String, dynamic>> invoiceForPrint(int id);
}
