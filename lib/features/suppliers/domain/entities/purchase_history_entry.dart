import 'package:equatable/equatable.dart';

/// Domain entity representing a purchase transaction history item for a supplier.
class PurchaseHistoryEntry extends Equatable {
  const PurchaseHistoryEntry({
    required this.id,
    required this.date,
    required this.productName,
    required this.productCode,
    required this.serialNumber,
    required this.quantity,
    required this.reason,
    required this.reference,
  });

  final int id;
  final DateTime date;
  final String productName;
  final String productCode;
  final String? serialNumber;
  final int quantity;
  final String? reason;
  final String? reference;

  @override
  List<Object?> get props => [id];
}
