// ===========================================================================
// Print Data Models — layout-independent data structures for ERP printing.
//
// Decouples document data from physical layout and print templates.
// Callers populate models; the Smart Layout Engine and Renderers consume them.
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

/// Data for Sales Invoices and Purchase Invoices.
class InvoicePrintData {
  const InvoicePrintData({
    required this.companyName,
    required this.invoiceNumber,
    required this.date,
    required this.customer,
    required this.type, // 'cash' | 'installment' | 'purchase' | etc.
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.paid,
    required this.remaining,
    this.notes,
    this.isPurchase = false,
    this.supplierName,
    this.taxAmount,
    this.cashierName,
    this.qrData,
  });

  final String companyName;
  final String invoiceNumber;
  final String date;
  final String customer;
  final String type;
  final List<PrintLineItem> items;
  final String subtotal;
  final String discount;
  final String total;
  final String paid;
  final String remaining;
  final String? notes;
  final bool isPurchase;
  final String? supplierName;
  final String? taxAmount;
  final String? cashierName;
  final String? qrData;

  String get partyName => isPurchase ? (supplierName ?? customer) : customer;
}

/// Data for an Installment Collection Receipt, Cash Receipt, or Payment Voucher.
class InstallmentReceiptPrintData {
  const InstallmentReceiptPrintData({
    required this.companyName,
    required this.receiptNumber,
    required this.date,
    required this.customer,
    required this.contract,
    required this.amount,
    this.paidAmount,
    this.remainingBalance,
    this.paymentMethod = 'كاش',
    this.installmentNumber,
    this.cashierName,
    this.notes,
    this.qrData,
    this.isVoucher = false,
    this.voucherType = 'قبض', // 'قبض' | 'صرف'
  });

  final String companyName;
  final String receiptNumber;
  final String date;
  final String customer;
  final String contract;
  final String amount;
  final String? paidAmount;
  final String? remainingBalance;
  final String paymentMethod;
  final String? installmentNumber;
  final String? cashierName;
  final String? notes;
  final String? qrData;
  final bool isVoucher;
  final String voucherType;
}

/// A single row in a statement invoice / transaction table.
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

/// A single row in a statement payment / receipt table.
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

/// Dynamic statement row representing any debit/credit ledger entry.
class StatementLedgerRow {
  const StatementLedgerRow({
    required this.date,
    required this.referenceNo,
    required this.description,
    required this.debit,
    required this.credit,
    required this.runningBalance,
  });

  final String date;
  final String referenceNo;
  final String description;
  final String debit;
  final String credit;
  final String runningBalance;
}

/// Data for Customer Account Statements and Supplier Account Statements.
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
    this.ledgerRows = const [],
    this.isSupplier = false,
    this.dateFrom,
    this.dateTo,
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
  final List<StatementLedgerRow> ledgerRows;
  final bool isSupplier;
  final String? dateFrom;
  final String? dateTo;
}

/// Data for a single barcode label.
class BarcodeLabelData {
  const BarcodeLabelData({
    required this.productName,
    required this.barcode,
    this.sellingPrice,
    this.serialNumber,
    this.companyName,
  });

  final String productName;
  final String barcode;
  final String? sellingPrice;
  final String? serialNumber;
  final String? companyName;
}

/// KPI / Metric card item for report headers.
class ReportSummaryMetric {
  const ReportSummaryMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;
}

/// Dynamic ERP Report Data (Inventory, Financial, Sales, Custom Reports).
class ERPReportPrintData {
  const ERPReportPrintData({
    required this.title,
    this.subtitle,
    required this.companyName,
    required this.generatedAt,
    this.summaryMetrics = const [],
    required this.columns,
    required this.rows,
    this.totalsRow,
    this.notes,
  });

  final String title;
  final String? subtitle;
  final String companyName;
  final String generatedAt;
  final List<ReportSummaryMetric> summaryMetrics;
  final List<String> columns;
  final List<List<String>> rows;
  final List<String>? totalsRow;
  final String? notes;
}

/// Enumerates every printable document type supported by Devixa ERP.
enum PrintDocumentType {
  salesInvoice,
  purchaseInvoice,
  installmentReceipt,
  cashReceipt,
  paymentReceipt,
  paymentVoucher,
  customerStatement,
  supplierStatement,
  barcodeLabel,
  inventoryReport,
  financialReport,
  genericReport,
}
