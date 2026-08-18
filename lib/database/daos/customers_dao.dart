import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/crm_tables.dart';

part 'customers_dao.g.dart';

/// Data Transfer Object representing a row item in the customer list query.
class CustomerListItem {
  CustomerListItem({
    required this.id,
    required this.code,
    required this.fullName,
    required this.phone,
    required this.nationalId,
    required this.status,
    required this.registrationDate,
    required this.branchId,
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
  final int? branchId;
  final int activeContracts;
  final double remaining;
}

/// DTO representing financial summary statistics for a customer profile.
class CustomerSummaryRow {
  CustomerSummaryRow({
    required this.totalPurchases,
    required this.remaining,
    required this.totalContracts,
    required this.activeContracts,
    required this.completedContracts,
    required this.overdueInstallments,
    required this.lastPayment,
  });
  final double totalPurchases;
  final double remaining;
  final int totalContracts;
  final int activeContracts;
  final int completedContracts;
  final int overdueInstallments;
  final DateTime? lastPayment;
}

/// DTO representing an installment contract summary row for a customer profile.
class ContractRow {
  ContractRow({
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
}

/// DTO representing a sales invoice row for a customer profile.
class InvoiceRow {
  InvoiceRow({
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
}

/// DTO representing an installment payment collection receipt row.
class PaymentRow {
  PaymentRow({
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
}

/// Data Access Object for managing Customer entities and CRM relational queries.
@DriftAccessor(tables: [Customers])
class CustomersDao extends DatabaseAccessor<AppDatabase>
    with _$CustomersDaoMixin {
  CustomersDao(super.db);

  int _sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

  // ---- Basic CRUD Operations ----

  /// Finds a single customer by unique ID.
  Future<Customer?> findById(int id) =>
      (select(customers)..where((c) => c.id.equals(id))).getSingleOrNull();

  /// Inserts a new customer record.
  Future<int> add(CustomersCompanion customer) =>
      into(customers).insert(customer);

  /// Replaces an existing customer record.
  Future<bool> edit(Customer customer) =>
      update(customers).replace(customer);

  /// Updates specified fields on a customer record.
  Future<int> updateFields(int id, CustomersCompanion data) =>
      (update(customers)..where((c) => c.id.equals(id))).write(data);

  /// Soft deletes (archives) a customer record.
  Future<void> archive(int id) {
    return (update(customers)..where((c) => c.id.equals(id))).write(
      CustomersCompanion(
        status: const Value('archived'),
        deletedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Checks if customer has existing financial invoices or contracts prohibiting hard deletion.
  Future<bool> hasFinancialRecords(int id) async {
    final row = await customSelect(
      "SELECT (SELECT COUNT(*) FROM invoices WHERE customer_id=? AND deleted_at IS NULL) + "
      "(SELECT COUNT(*) FROM installment_contracts WHERE customer_id=?) AS c",
      variables: [Variable.withInt(id), Variable.withInt(id)],
    ).getSingle();
    return row.read<int>('c') > 0;
  }

  /// Verifies if a National ID already exists on another active customer record.
  Future<bool> nationalIdExists(String nationalId, {int? excludeId}) async {
    final q = select(customers)
      ..where((c) =>
          c.nationalId.equals(nationalId) & c.deletedAt.isNull());
    final rows = await q.get();
    return rows.any((r) => r.id != excludeId);
  }

  /// Verifies if a phone number already exists on another active customer record.
  Future<bool> phoneExists(String phone, {int? excludeId}) async {
    final rows = await (select(customers)
          ..where((c) => c.phone.equals(phone) & c.deletedAt.isNull()))
        .get();
    return rows.any((r) => r.id != excludeId);
  }

  /// Generates next unique customer sequential code (e.g. `C-000001`).
  Future<String> nextCode() async {
    final row = await customSelect(
      "SELECT COALESCE(MAX(id),0)+1 AS n FROM customers",
    ).getSingle();
    final n = row.read<int>('n');
    return 'C-${n.toString().padLeft(6, '0')}';
  }

  // ---- Query Customer List with Search & Filtering ----
  Future<List<CustomerListItem>> list({
    String? search,
    String? status,
    bool onlyOverdue = false,
  }) async {

    final where = <String>['c.deleted_at IS NULL'];
    final vars = <Variable>[];
    if (status != null && status.isNotEmpty) {
      where.add('c.status = ?');
      vars.add(Variable.withString(status));
    }
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add(
          '(c.full_name LIKE ? OR c.phone LIKE ? OR c.national_id LIKE ? OR c.code LIKE ?)');
      vars.addAll([
        Variable.withString(like),
        Variable.withString(like),
        Variable.withString(like),
        Variable.withString(like),
      ]);
    }
    final overdueHaving = onlyOverdue
        ? "AND (SELECT COUNT(*) FROM installments i JOIN installment_contracts ct ON ct.id=i.contract_id WHERE ct.customer_id=c.id AND i.status IN ('pending','late') AND i.due_date < ${_sec(DateTime.now())}) > 0"
        : '';
    final rows = await customSelect(
      "SELECT c.id, c.code, c.full_name AS name, c.phone, c.national_id AS nid, "
      "c.status, c.registration_date AS reg, c.branch_id AS bid, "
      "(SELECT COUNT(*) FROM installment_contracts ct WHERE ct.customer_id=c.id AND ct.status='active') AS active_contracts, "
      "(SELECT COALESCE(SUM(remaining),0) FROM invoices WHERE customer_id=c.id AND status='active' AND deleted_at IS NULL) AS remaining "
      "FROM customers c WHERE ${where.join(' AND ')} $overdueHaving "
      "ORDER BY c.created_at DESC LIMIT 300",
      variables: vars,
    ).get();
    return rows
        .map((r) => CustomerListItem(
              id: r.read<int>('id'),
              code: r.read<String>('code'),
              fullName: r.read<String>('name'),
              phone: r.read<String>('phone'),
              nationalId: r.read<String?>('nid'),
              status: r.read<String>('status'),
              registrationDate: r.read<DateTime>('reg'),
              branchId: r.read<int?>('bid'),
              activeContracts: r.read<int>('active_contracts'),
              remaining: r.read<double>('remaining'),
            ))
        .toList();
  }

  // ---- الملخص المالي ----
  Future<CustomerSummaryRow> summary(int customerId) async {
    // Sync any invoices with existing contracts to fix legacy or unsynced records
    await customStatement(
      "UPDATE invoices SET "
      "remaining = (SELECT remaining_amount FROM installment_contracts WHERE invoice_id = invoices.id), "
      "paid = total - (SELECT remaining_amount FROM installment_contracts WHERE invoice_id = invoices.id) "
      "WHERE customer_id = ? AND id IN (SELECT invoice_id FROM installment_contracts WHERE invoice_id IS NOT NULL)",
      [customerId],
    );

    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final c = customerId;
    final row = await customSelect(
      "SELECT "
      "(SELECT COALESCE(SUM(total),0) FROM invoices WHERE customer_id=? AND status='active' AND deleted_at IS NULL) AS purchases, "
      "(SELECT COUNT(*) FROM installment_contracts WHERE customer_id=?) AS total_contracts, "
      "(SELECT COUNT(*) FROM installment_contracts WHERE customer_id=? AND status='active') AS active_contracts, "
      "(SELECT COUNT(*) FROM installment_contracts WHERE customer_id=? AND status='completed') AS completed_contracts, "
      "(SELECT COALESCE(SUM(remaining),0) FROM invoices WHERE customer_id=? AND status='active' AND deleted_at IS NULL) AS remaining, "
      "(SELECT COUNT(*) FROM installments i JOIN installment_contracts ct ON ct.id=i.contract_id WHERE ct.customer_id=? AND i.status IN ('pending','late') AND i.due_date < ?) AS overdue, "
      "(SELECT MAX(p.payment_date) FROM installment_payments p JOIN installments i ON i.id=p.installment_id JOIN installment_contracts ct ON ct.id=i.contract_id WHERE ct.customer_id=?) AS last_payment",
      variables: [
        Variable.withInt(c),
        Variable.withInt(c),
        Variable.withInt(c),
        Variable.withInt(c),
        Variable.withInt(c),
        Variable.withInt(c),
        Variable.withInt(_sec(todayStart)),
        Variable.withInt(c),
      ],
    ).getSingle();
    return CustomerSummaryRow(
      totalPurchases: row.read<double>('purchases'),
      remaining: row.read<double>('remaining'),
      totalContracts: row.read<int>('total_contracts'),
      activeContracts: row.read<int>('active_contracts'),
      completedContracts: row.read<int>('completed_contracts'),
      overdueInstallments: row.read<int>('overdue'),
      lastPayment: row.read<DateTime?>('last_payment'),
    );
  }

  Future<List<ContractRow>> contracts(int customerId) async {
    final rows = await customSelect(
      "SELECT ct.id, ct.contract_number AS num, ct.invoice_id, ct.created_at AS date, "
      "ct.down_payment AS down, ct.monthly_amount AS monthly, ct.remaining_amount AS remaining, ct.status, "
      "(SELECT COUNT(*) FROM installments i WHERE i.contract_id=ct.id AND i.status IN ('pending','late')) AS remaining_count, "
      "(SELECT MIN(i.due_date) FROM installments i WHERE i.contract_id=ct.id AND i.status IN ('pending','late')) AS next_due, "
      "inv.invoice_number AS invoice_number "
      "FROM installment_contracts ct LEFT JOIN invoices inv ON inv.id=ct.invoice_id "
      "WHERE ct.customer_id=? ORDER BY ct.created_at DESC",
      variables: [Variable.withInt(customerId)],
    ).get();
    return rows
        .map((r) => ContractRow(
              id: r.read<int>('id'),
              contractNumber: r.read<String>('num'),
              invoiceNumber: r.read<String?>('invoice_number'),
              date: r.read<DateTime>('date'),
              downPayment: r.read<double>('down'),
              monthlyAmount: r.read<double>('monthly'),
              remainingAmount: r.read<double>('remaining'),
              remainingInstallments: r.read<int>('remaining_count'),
              nextDueDate: r.read<DateTime?>('next_due'),
              status: r.read<String>('status'),
            ))
        .toList();
  }

  Future<List<InvoiceRow>> invoices(int customerId) async {
    final rows = await customSelect(
      "SELECT inv.id, inv.invoice_number AS num, inv.invoice_date AS date, inv.type, "
      "inv.total, inv.remaining, inv.status, COALESCE(u.full_name,'') AS emp "
      "FROM invoices inv LEFT JOIN users u ON u.id=inv.employee_id "
      "WHERE inv.customer_id=? AND inv.deleted_at IS NULL ORDER BY inv.invoice_date DESC",
      variables: [Variable.withInt(customerId)],
    ).get();
    return rows
        .map((r) => InvoiceRow(
              id: r.read<int>('id'),
              invoiceNumber: r.read<String>('num'),
              date: r.read<DateTime>('date'),
              type: r.read<String>('type'),
              total: r.read<double>('total'),
              remaining: r.read<double>('remaining'),
              status: r.read<String>('status'),
              employee: r.read<String>('emp'),
            ))
        .toList();
  }

  Future<List<PaymentRow>> payments(int customerId) async {
    final rows = await customSelect(
      "SELECT p.receipt_number AS rcpt, p.payment_date AS date, p.amount, "
      "COALESCE(u.full_name,'') AS emp, p.notes "
      "FROM installment_payments p "
      "JOIN installments i ON i.id=p.installment_id "
      "JOIN installment_contracts ct ON ct.id=i.contract_id "
      "LEFT JOIN users u ON u.id=p.employee_id "
      "WHERE ct.customer_id=? ORDER BY p.payment_date DESC",
      variables: [Variable.withInt(customerId)],
    ).get();
    return rows
        .map((r) => PaymentRow(
              receiptNumber: r.read<String?>('rcpt'),
              date: r.read<DateTime>('date'),
              amount: r.read<double>('amount'),
              employee: r.read<String>('emp'),
              notes: r.read<String?>('notes'),
            ))
        .toList();
  }
}
