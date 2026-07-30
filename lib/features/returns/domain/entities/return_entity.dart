import 'package:equatable/equatable.dart';

/// عنصر قائمة المرتجعات.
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

/// عنصر في المرتجع.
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

/// تفاصيل المرتجع الكاملة.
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

/// صنف فاتورة متاح للاسترجاع.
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

/// نتيجة بحث الفواتير لإنشاء مرتجع.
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

/// صنف محدد للاسترجاع في نموذج الإنشاء.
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

/// مدخلات إنشاء مرتجع.
class ReturnCreateInput extends Equatable {
  const ReturnCreateInput({
    required this.invoiceId,
    this.customerId,
    this.employeeId,
    this.reason,
    required this.selectedItems,
  });

  final int invoiceId;
  final int? customerId;
  final int? employeeId;
  final String? reason;
  final List<ReturnSelectedItem> selectedItems;

  @override
  List<Object?> get props => [invoiceId, selectedItems];
}
