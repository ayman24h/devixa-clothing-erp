/// Core domain enumeration types across the Devixa ERP System.

/// Lifecycle status of a serial number item in inventory.
enum SerialStatus {
  available, // Available for sale/transfer
  reserved, // Reserved for pending order
  sold, // Sold to customer
  returned, // Returned by customer
  damaged, // Marked damaged
  lost, // Marked lost
}

/// Payment term type for sales invoices.
enum InvoiceType {
  cash, // Immediate cash payment
  installment, // Installment payment plan
}

/// Operational status of a sales invoice.
enum InvoiceStatus {
  active, // Active valid invoice
  cancelled, // Voided/cancelled invoice
  returned, // Fully or partially returned
}

/// Payment status of an individual installment payment schedule item.
enum InstallmentStatus {
  pending, // Pending due date
  paid, // Paid in full
  late, // Overdue/late payment
  cancelled, // Cancelled schedule item
}

/// Status of an installment payment contract.
enum ContractStatus {
  active, // Active contract in progress
  completed, // All installments settled
  defaulted, // Defaulted payment contract
  cancelled, // Terminated contract
}

/// Type of inventory stock transaction movement.
enum StockMovementType {
  purchase, // Inbound purchase receipt
  sale, // Outbound customer sale
  returned, // Stock return item
  transfer, // Branch stock transfer
  adjustment, // Inventory audit adjustment
  damage, // Written off as damaged
  loss, // Written off as lost
}

/// Type of financial cash transaction ledger entry.
enum CashTransactionType {
  income, // Operational income
  expense, // Operational expense
  installment, // Installment collection
  refund, // Cash refund
}

/// System record status flag.
enum RecordStatus {
  active, // Active entity record
  inactive, // Deactivated/disabled record
}

/// Priority tier for system notifications and alerts.
enum NotificationPriority { low, normal, high, critical }

/// Convenience extension providing string name value access for enums.
extension EnumName on Enum {
  String get value => name;
}

