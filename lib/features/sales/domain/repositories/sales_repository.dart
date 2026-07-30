import '../../../../core/utils/result.dart';
import '../entities/sale.dart';

class SaleInput {
  SaleInput({
    this.customerId,
    this.branchId,
    this.employeeId,
    required this.isInstallment,
    required this.discount,
    required this.downPayment,
    required this.installmentCount,
    required this.installmentPercentage,
    required this.lines,
  });
  final int? customerId;
  final int? branchId;
  final int? employeeId;
  final bool isInstallment;
  final double discount;
  final double downPayment;
  final int installmentCount;
  final double installmentPercentage;
  final List<CartLine> lines;
}

abstract class SalesRepository {
  Future<Result<SaleScan>> scan(String barcode);
  Future<Result<int>> createSale(SaleInput input);
  Future<Map<String, dynamic>> invoiceForPrint(int invoiceId);
}
