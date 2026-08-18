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

  double get subtotal => lines.fold(
        0.0,
        (sum, l) => sum + l.priceFor(isInstallment, installmentPercentage),
      );

  double get total {
    final t = subtotal - discount;
    return t < 0 ? 0 : t;
  }
}

abstract class SalesRepository {
  Future<Result<SaleScan>> scan(String barcode);
  Future<Result<int>> createSale(SaleInput input);
  Future<Map<String, dynamic>> invoiceForPrint(int invoiceId);
}
