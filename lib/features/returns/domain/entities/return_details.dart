import 'package:equatable/equatable.dart';

import 'return_item_entry.dart';

/// Aggregated domain entity representing full return details including line items.
class ReturnDetails extends Equatable {
  const ReturnDetails({
    required this.id,
    required this.returnNumber,
    required this.returnDate,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.customerId,
    required this.customerName,
    required this.employeeName,
    required this.reason,
    required this.status,
    required this.approvedBy,
    required this.approvedByName,
    required this.approvedAt,
    required this.items,
  });

  final int id;
  final String returnNumber;
  final DateTime returnDate;
  final int invoiceId;
  final String invoiceNumber;
  final int? customerId;
  final String customerName;
  final String employeeName;
  final String? reason;
  final String status;
  final int? approvedBy;
  final String? approvedByName;
  final DateTime? approvedAt;
  final List<ReturnItemEntry> items;

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  @override
  List<Object?> get props => [id, status, items];
}
