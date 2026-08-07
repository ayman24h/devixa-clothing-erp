import 'package:equatable/equatable.dart';

/// Domain entity representing invoice search result entry during return creation.
class InvoiceSearchEntry extends Equatable {
  const InvoiceSearchEntry({
    required this.id,
    required this.invoiceNumber,
    required this.date,
    required this.customerName,
    required this.total,
    required this.type,
    required this.itemsCount,
  });

  final int id;
  final String invoiceNumber;
  final DateTime date;
  final String customerName;
  final double total;
  final String type;
  final int itemsCount;

  @override
  List<Object?> get props => [id, invoiceNumber];
}
