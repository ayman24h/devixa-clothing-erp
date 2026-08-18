import 'package:equatable/equatable.dart';

export 'cart_line.dart';

/// Domain entity representing barcode scan result in POS sales terminal.
class SaleScan extends Equatable {
  const SaleScan({
    required this.serialId,
    required this.serialNumber,
    required this.productId,
    required this.productName,
    required this.cashPrice,
    required this.warrantyMonths,
    required this.status,
    this.purchasePrice = 0.0,
  });
  final int serialId;
  final String serialNumber;
  final int productId;
  final String productName;
  final double cashPrice;
  final int warrantyMonths;
  final String status;
  final double purchasePrice;

  bool get isAvailable => status == 'available';

  /// Calculates installment unit price based on markup percentage.
  double installmentPriceFor(double percentage) =>
      cashPrice * (1 + percentage / 100);

  @override
  List<Object?> get props => [serialId];
}

