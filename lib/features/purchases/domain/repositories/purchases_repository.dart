import '../../../../core/utils/result.dart';
import '../entities/purchase.dart';

abstract class PurchasesRepository {
  Future<Result<List<PurchaseInvoice>>> getPurchases({
    String? search,
    String? status,
    String? paymentMethod,
    DateTime? dateFrom,
    DateTime? dateTo,
  });

  Future<Result<PurchaseInvoice>> getPurchase(int id);

  Future<Result<int>> createPurchase(PurchaseInvoice invoice);

  Future<Result<String>> nextInvoiceNumber();

  Future<Result<PurchaseSummary>> getSummary({
    DateTime? dateFrom,
    DateTime? dateTo,
  });
}
