import 'package:equatable/equatable.dart';

/// نتيجة مسح سيريال في نقطة البيع.
class SaleScan extends Equatable {
  const SaleScan({
    required this.serialId,
    required this.serialNumber,
    required this.productId,
    required this.productName,
    required this.cashPrice,
    required this.warrantyMonths,
    required this.status,
  });
  final int serialId;
  final String serialNumber;
  final int productId;
  final String productName;
  final double cashPrice;
  final int warrantyMonths;
  final String status;

  bool get isAvailable => status == 'available';

  /// حساب سعر التقسيط بناءً على نسبة مئوية.
  double installmentPriceFor(double percentage) =>
      cashPrice * (1 + percentage / 100);

  @override
  List<Object?> get props => [serialId];
}

/// بند في سلة البيع.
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

  /// سعر التقسيط = السعر النقدي × (1 + نسبة/100).
  double installmentPrice(double percentage) =>
      cashPrice * (1 + percentage / 100);

  /// السعر حسب نوع البيع ونسبة التقسيط.
  double priceFor(bool isInstallment, double installmentPercentage) =>
      isInstallment ? installmentPrice(installmentPercentage) : cashPrice;

  @override
  List<Object?> get props => [serialId];
}
