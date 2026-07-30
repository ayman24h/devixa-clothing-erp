import 'package:equatable/equatable.dart';

class DueInstallmentEntry extends Equatable {
  const DueInstallmentEntry({
    required this.installmentId,
    required this.contractId,
    required this.contractNumber,
    required this.installmentNumber,
    required this.customerId,
    required this.customerName,
    required this.customerCode,
    required this.phone,
    required this.amount,
    required this.paidAmount,
    required this.dueDate,
    required this.status,
  });
  final int installmentId;
  final int contractId;
  final String contractNumber;
  final int installmentNumber;
  final int customerId;
  final String customerName;
  final String customerCode;
  final String phone;
  final double amount;
  final double paidAmount;
  final DateTime dueDate;
  final String status;

  double get remaining => amount - paidAmount;
  int get daysLate {
    final now = DateTime.now();
    final t = DateTime(now.year, now.month, now.day);
    return dueDate.isBefore(t) ? t.difference(dueDate).inDays : 0;
  }

  bool get isOverdue => daysLate > 0;

  @override
  List<Object?> get props => [installmentId, paidAmount, status];
}

/// صف في جدول أقساط العقد.
class ScheduleEntry extends Equatable {
  const ScheduleEntry({
    required this.installmentNumber,
    required this.dueDate,
    required this.amount,
    required this.paidAmount,
    required this.status,
    required this.paymentDate,
  });
  final int installmentNumber;
  final DateTime dueDate;
  final double amount;
  final double paidAmount;
  final String status;
  final DateTime? paymentDate;

  double get remaining => amount - paidAmount;

  @override
  List<Object?> get props => [installmentNumber, paidAmount, status];
}
