import 'package:equatable/equatable.dart';

/// Domain entity representing a line item in a sales return transaction.
class ReturnItemEntry extends Equatable {
  const ReturnItemEntry({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.serialId,
    required this.serialNumber,
    required this.reason,
    required this.condition,
  });

  final int id;
  final int productId;
  final String productName;
  final String productCode;
  final int? serialId;
  final String? serialNumber;
  final String? reason;
  final String? condition;

  @override
  List<Object?> get props => [id, serialId];
}
