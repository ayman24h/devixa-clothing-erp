import 'package:equatable/equatable.dart';

/// Domain entity representing a selected line item in return creation form.
class ReturnSelectedItem extends Equatable {
  const ReturnSelectedItem({
    required this.invoiceItemId,
    required this.serialId,
    required this.productId,
    required this.productName,
    required this.serialNumber,
    this.itemReason,
    this.condition,
  });

  final int invoiceItemId;
  final int? serialId;
  final int productId;
  final String productName;
  final String? serialNumber;
  final String? itemReason;
  final String? condition;

  @override
  List<Object?> get props => [invoiceItemId, serialId];
}
