import 'package:equatable/equatable.dart';

class InvoiceListEntry extends Equatable {
  const InvoiceListEntry({
    required this.id,
    required this.number,
    required this.date,
    required this.type,
    required this.customer,
    required this.employee,
    required this.total,
    required this.paid,
    required this.remaining,
    required this.status,
    required this.itemsCount,
  });
  final int id;
  final String number;
  final DateTime date;
  final String type;
  final String customer;
  final String employee;
  final double total;
  final double paid;
  final double remaining;
  final String status;
  final int itemsCount;

  @override
  List<Object?> get props => [id, status, total];
}

class InvoiceItemEntry extends Equatable {
  const InvoiceItemEntry({
    required this.product,
    required this.serial,
    required this.price,
    required this.total,
  });
  final String product;
  final String? serial;
  final double price;
  final double total;
  @override
  List<Object?> get props => [product, serial];
}

class InvoiceDetails extends Equatable {
  const InvoiceDetails({
    required this.id,
    required this.number,
    required this.date,
    required this.type,
    required this.customerId,
    required this.customer,
    required this.employee,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.paid,
    required this.remaining,
    required this.status,
    required this.notes,
    required this.items,
  });
  final int id;
  final String number;
  final DateTime date;
  final String type;
  final int? customerId;
  final String customer;
  final String employee;
  final double subtotal;
  final double discount;
  final double total;
  final double paid;
  final double remaining;
  final String status;
  final String? notes;
  final List<InvoiceItemEntry> items;

  bool get isActive => status == 'active';
  bool get isInstallment => type == 'installment';

  @override
  List<Object?> get props => [id, status, total, items];
}

class InvoicePaymentEntry extends Equatable {
  const InvoicePaymentEntry({
    required this.id,
    required this.receiptNumber,
    required this.date,
    required this.amount,
    required this.employee,
    required this.notes,
  });

  final int id;
  final String? receiptNumber;
  final DateTime date;
  final double amount;
  final String employee;
  final String? notes;

  @override
  List<Object?> get props => [id, receiptNumber, amount, date];
}
