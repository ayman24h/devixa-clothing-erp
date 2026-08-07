import 'package:equatable/equatable.dart';

/// Domain entity representing a summary entry in the returns list.
class ReturnListEntry extends Equatable {
  const ReturnListEntry({
    required this.id,
    required this.returnNumber,
    required this.returnDate,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.customerName,
    required this.employeeName,
    required this.reason,
    required this.status,
    required this.itemsCount,
  });

  final int id;
  final String returnNumber;
  final DateTime returnDate;
  final int invoiceId;
  final String invoiceNumber;
  final String customerName;
  final String employeeName;
  final String? reason;
  final String status;
  final int itemsCount;

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  @override
  List<Object?> get props => [id, status, returnNumber];
}
