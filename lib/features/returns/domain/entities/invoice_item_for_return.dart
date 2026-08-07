import 'package:equatable/equatable.dart';

/// Domain entity representing an invoice line item eligible for return selection.
class InvoiceItemForReturn extends Equatable {
  const InvoiceItemForReturn({
    required this.invoiceItemId,
    required this.serialId,
    required this.serialNumber,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.price,
    required this.alreadyReturned,
  });

  final int invoiceItemId;
  final int? serialId;
  final String? serialNumber;
  final int productId;
  final String productName;
  final String productCode;
  final double price;
  final bool alreadyReturned;

  @override
  List<Object?> get props => [invoiceItemId, serialId];
}
