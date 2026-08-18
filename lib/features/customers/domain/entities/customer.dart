import 'package:equatable/equatable.dart';

/// كيان العميل (طبقة Domain).
class Customer extends Equatable {
  const Customer({
    this.id,
    this.code = '',
    required this.fullName,
    required this.phone,
    this.altPhone,
    this.nationalId,
    this.address,
    this.city,
    this.governorate,
    this.occupation,
    this.employer,
    this.monthlyIncome,
    this.guarantorName,
    this.guarantorPhone,
    this.birthDate,
    this.gender,
    this.notes,
    this.status = 'active',
    this.branchId,
    this.registrationDate,
  });

  final int? id;
  final String code;
  final String fullName;
  final String phone;
  final String? altPhone;
  final String? nationalId;
  final String? address;
  final String? city;
  final String? governorate;
  final String? occupation;
  final String? employer;
  final double? monthlyIncome;
  final String? guarantorName;
  final String? guarantorPhone;
  final DateTime? birthDate;
  final String? gender;
  final String? notes;
  final String status;
  final int? branchId;
  final DateTime? registrationDate;

  @override
  List<Object?> get props => [id, code, fullName, phone, nationalId, status];
}

/// عنصر في قائمة العملاء (مع إجماليات).
class CustomerListEntry extends Equatable {
  const CustomerListEntry({
    required this.id,
    required this.code,
    required this.fullName,
    required this.phone,
    required this.nationalId,
    required this.status,
    required this.registrationDate,
    required this.activeContracts,
    required this.remaining,
  });

  final int id;
  final String code;
  final String fullName;
  final String phone;
  final String? nationalId;
  final String status;
  final DateTime registrationDate;
  final int activeContracts;
  final double remaining;

  @override
  List<Object?> get props => [id, code, remaining, activeContracts];
}

class FinancialSummary extends Equatable {
  const FinancialSummary({
    required this.totalPurchases,
    required this.totalPaid,
    required this.remaining,
    required this.totalContracts,
    required this.activeContracts,
    required this.completedContracts,
    required this.overdueInstallments,
    required this.lastPayment,
  });

  final double totalPurchases;
  final double totalPaid;
  final double remaining;
  final int totalContracts;
  final int activeContracts;
  final int completedContracts;
  final int overdueInstallments;
  final DateTime? lastPayment;

  @override
  List<Object?> get props => [totalPurchases, remaining, totalContracts];
}

class ContractEntry extends Equatable {
  const ContractEntry({
    required this.id,
    required this.contractNumber,
    required this.invoiceNumber,
    required this.date,
    required this.downPayment,
    required this.monthlyAmount,
    required this.remainingAmount,
    required this.remainingInstallments,
    required this.nextDueDate,
    required this.status,
  });
  final int id;
  final String contractNumber;
  final String? invoiceNumber;
  final DateTime date;
  final double downPayment;
  final double monthlyAmount;
  final double remainingAmount;
  final int remainingInstallments;
  final DateTime? nextDueDate;
  final String status;
  @override
  List<Object?> get props => [id];
}

class InvoiceEntry extends Equatable {
  const InvoiceEntry({
    required this.id,
    required this.invoiceNumber,
    required this.date,
    required this.type,
    required this.total,
    required this.remaining,
    required this.status,
    required this.employee,
  });
  final int id;
  final String invoiceNumber;
  final DateTime date;
  final String type;
  final double total;
  final double remaining;
  final String status;
  final String employee;
  @override
  List<Object?> get props => [id, invoiceNumber];
}

class PaymentEntry extends Equatable {
  const PaymentEntry({
    required this.receiptNumber,
    required this.date,
    required this.amount,
    required this.employee,
    required this.notes,
  });
  final String? receiptNumber;
  final DateTime date;
  final double amount;
  final String employee;
  final String? notes;
  @override
  List<Object?> get props => [receiptNumber, date, amount];
}

/// الملف الكامل للعميل.
class CustomerProfile extends Equatable {
  const CustomerProfile({
    required this.customer,
    required this.summary,
    required this.contracts,
    required this.invoices,
    required this.payments,
  });

  final Customer customer;
  final FinancialSummary summary;
  final List<ContractEntry> contracts;
  final List<InvoiceEntry> invoices;
  final List<PaymentEntry> payments;

  @override
  List<Object?> get props => [customer, summary];
}
