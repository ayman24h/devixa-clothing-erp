// ===========================================================================
// Print Data Models — layout-independent data structures for printing.
//
// These models decouple invoice/receipt/label *data* from any specific
// printable *layout*.  Callers populate them from repositories; templates
// consume them to build pw.Documents in whatever page format they choose.
//
// Adding a new document type only requires adding a model here — no template
// or service changes needed.
// ===========================================================================

/// A single line item inside an invoice or receipt.
class PrintLineItem {
  const PrintLineItem({
    required this.product,
    this.serial,
    required this.price,
    this.quantity = 1,
    required this.total,
  });

  final String product;
  final String? serial;
  final String price; // pre-formatted currency string
  final int quantity;
  final String total; // pre-formatted currency string
}

/// Data for a sales / purchase / generic invoice receipt.
class InvoicePrintData {
  const InvoicePrintData({
    required this.companyName,
    required this.invoiceNumber,
    required this.date,
    required this.customer,
    required this.type,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.paid,
    required this.remaining,
    this.notes,
  });

  final String companyName;
  final String invoiceNumber;
  final String date;
  final String customer;
  final String type; // 'cash' | 'installment' | 'purchase' | …
  final List<PrintLineItem> items;
  final String subtotal;
  final String discount;
  final String total;
  final String paid;
  final String remaining;
  final String? notes;
}

/// Data for an installment collection receipt.
class InstallmentReceiptPrintData {
  const InstallmentReceiptPrintData({
    required this.companyName,
    required this.receiptNumber,
    required this.date,
    required this.customer,
    required this.contract,
    required this.amount,
  });

  final String companyName;
  final String receiptNumber;
  final String date;
  final String customer;
  final String contract;
  final String amount;
}

/// A single row in a customer statement's invoice table.
class StatementInvoiceRow {
  const StatementInvoiceRow({
    required this.invoiceNumber,
    required this.date,
    required this.type,
    required this.total,
    required this.remaining,
  });

  final String invoiceNumber;
  final String date;
  final String type;
  final String total;
  final String remaining;
}

/// A single row in a customer statement's payment table.
class StatementPaymentRow {
  const StatementPaymentRow({
    required this.receiptNumber,
    required this.date,
    required this.amount,
    required this.employee,
  });

  final String receiptNumber;
  final String date;
  final String amount;
  final String employee;
}

/// Data for a customer account statement.
class CustomerStatementPrintData {
  const CustomerStatementPrintData({
    required this.companyName,
    required this.customerName,
    required this.customerCode,
    required this.phone,
    required this.totalPurchases,
    required this.totalPaid,
    required this.remaining,
    required this.invoiceRows,
    required this.paymentRows,
  });

  final String companyName;
  final String customerName;
  final String customerCode;
  final String phone;
  final String totalPurchases;
  final String totalPaid;
  final String remaining;
  final List<StatementInvoiceRow> invoiceRows;
  final List<StatementPaymentRow> paymentRows;
}

/// Data for a single barcode label.
class BarcodeLabelData {
  const BarcodeLabelData({
    required this.productName,
    required this.barcode,
    this.sellingPrice,
  });

  final String productName;
  final String barcode;
  final String? sellingPrice; // null when not available
}

/// Enumerates every printable document type the system supports.
enum PrintDocumentType {
  salesInvoice,
  purchaseInvoice,
  installmentReceipt,
  paymentReceipt,
  customerStatement,
  barcodeLabel,
}
