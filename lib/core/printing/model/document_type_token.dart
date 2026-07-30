// ===========================================================================
// Document-type tokens — the single mapping between the code enum
// `PrintDocumentType` and the stable snake_case strings persisted in the
// database (PrintTemplates.documentType / PrintAssignments.documentType).
//
// Keeping this in ONE place prevents the enum/DB drift that previously existed
// (e.g. code `customerStatement` vs DB `statement`).
// ===========================================================================

import '../print_data_models.dart';

extension PrintDocumentTypeToken on PrintDocumentType {
  /// Stable snake_case token stored in the database.
  String get dbToken {
    switch (this) {
      case PrintDocumentType.salesInvoice:
        return 'sales_invoice';
      case PrintDocumentType.installmentReceipt:
        return 'installment_receipt';
      case PrintDocumentType.customerStatement:
        return 'customer_statement';
      case PrintDocumentType.barcodeLabel:
        return 'barcode_label';
      case PrintDocumentType.purchaseInvoice:
        return 'purchase_invoice';
      case PrintDocumentType.paymentReceipt:
        return 'payment_receipt';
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
