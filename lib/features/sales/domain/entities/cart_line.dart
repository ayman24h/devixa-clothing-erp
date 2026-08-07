import 'package:equatable/equatable.dart';

/// Domain entity representing an individual item line in POS sales shopping cart.
class CartLine extends Equatable {
  const CartLine({
    required this.serialId,
    required this.serialNumber,
    required this.productId,
    required this.productName,
    required this.cashPrice,
    required this.warrantyMonths,
  });
  final int serialId;
  final String serialNumber;
  final int productId;
  final String productName;
  final double cashPrice;
  final int warrantyMonths;

  /// Returns calculated installment unit price given installment markup percentage.
  double installmentPrice(double percentage) =>
      cashPrice * (1 + percentage / 100);

  /// Returns effective unit price according to sale payment mode (cash vs installment).
  double priceFor(bool isInstallment, double installmentPercentage) =>
      isInstallment ? installmentPrice(installmentPercentage) : cashPrice;

  @override
  List<Object?> get props => [serialId];
}
