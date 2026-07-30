class PurchaseInvoiceItem {
  const PurchaseInvoiceItem({
    this.id,
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.quantity,
    required this.purchasePrice,
    required this.total,
  });

  final int? id;
  final int productId;
  final String productCode;
  final String productName;
  final int quantity;
  final double purchasePrice;
  final double total;

  PurchaseInvoiceItem copyWith({
    int? id,
    int? productId,
    String? productCode,
    String? productName,
    int? quantity,
    double? purchasePrice,
    double? total,
  }) {
    return PurchaseInvoiceItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productCode: productCode ?? this.productCode,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      total: total ?? this.total,
    );
  }
}

class PurchaseInvoice {
  const PurchaseInvoice({
    this.id,
    required this.invoiceNumber,
    required this.invoiceDate,
    this.supplierId,
    this.supplierName = '',
    required this.paymentMethod,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.paid,
    required this.remaining,
    this.notes,
    this.status = 'active',
    this.items = const [],
    this.createdAt,
  });

  final int? id;
  final String invoiceNumber;
  final DateTime invoiceDate;
  final int? supplierId;
  final String supplierName;
  final String paymentMethod;
  final double subtotal;
  final double discount;
  final double total;
  final double paid;
  final double remaining;
  final String? notes;
  final String status;
  final List<PurchaseInvoiceItem> items;
  final DateTime? createdAt;
}

class PurchaseSummary {
  const PurchaseSummary({
    required this.totalCount,
    required this.totalAmount,
    required this.cashAmount,
    required this.creditAmount,
  });

  final int totalCount;
  final double totalAmount;
  final double cashAmount;
  final double creditAmount;
}
