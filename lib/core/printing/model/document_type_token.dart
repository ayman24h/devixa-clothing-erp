// ===========================================================================
// Document-type tokens — single source of truth mapping PrintDocumentType enum
// to stable snake_case DB tokens (PrintTemplates.documentType / PrintAssignments.documentType).
// ===========================================================================

import '../print_data_models.dart';

extension PrintDocumentTypeToken on PrintDocumentType {
  /// Stable snake_case token stored in the database.
  String get dbToken {
    switch (this) {
      case PrintDocumentType.salesInvoice:
        return 'sales_invoice';
      case PrintDocumentType.purchaseInvoice:
        return 'purchase_invoice';
      case PrintDocumentType.installmentReceipt:
        return 'installment_receipt';
      case PrintDocumentType.cashReceipt:
        return 'cash_receipt';
      case PrintDocumentType.paymentReceipt:
        return 'payment_receipt';
      case PrintDocumentType.paymentVoucher:
        return 'payment_voucher';
      case PrintDocumentType.customerStatement:
        return 'customer_statement';
      case PrintDocumentType.supplierStatement:
        return 'supplier_statement';
      case PrintDocumentType.barcodeLabel:
        return 'barcode_label';
      case PrintDocumentType.inventoryReport:
        return 'inventory_report';
      case PrintDocumentType.financialReport:
        return 'financial_report';
      case PrintDocumentType.genericReport:
        return 'generic_report';
    }
  }
}

/// Reverse lookup: DB token → enum (null when unknown).
PrintDocumentType? printDocumentTypeFromToken(String token) {
  for (final t in PrintDocumentType.values) {
    if (t.dbToken == token) return t;
  }
  return null;
}
