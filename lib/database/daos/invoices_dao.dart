import 'package:drift/drift.dart';

import '../../core/enums/enums.dart';
import '../app_database.dart';

part 'invoices_dao.g.dart';

class InvoiceListRow {
  InvoiceListRow({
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
}

class InvoiceItemRow {
  InvoiceItemRow({
    required this.product,
    required this.serial,
    required this.price,
    required this.total,
  });
  final String product;
  final String? serial;
  final double price;
  final double total;
}

class InvoiceHeaderRow {
  InvoiceHeaderRow({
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
}

@DriftAccessor()
class InvoicesDao extends DatabaseAccessor<AppDatabase>
    with _$InvoicesDaoMixin {
  InvoicesDao(super.db);

  Future<List<InvoiceListRow>> list({
    String? search,
    String? type,
    String? status,
  }) async {
    final where = <String>['i.deleted_at IS NULL'];
    final vars = <Variable>[];
    if (type != null && type.isNotEmpty) {
      where.add('i.type = ?');
      vars.add(Variable.withString(type));
    }
    if (status != null && status.isNotEmpty) {
      where.add('i.status = ?');
      vars.add(Variable.withString(status));
    }
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add('(i.invoice_number LIKE ? OR c.full_name LIKE ?)');
      vars.addAll([Variable.withString(like), Variable.withString(like)]);
    }
    final rows = await customSelect(
      "SELECT i.id, i.invoice_number AS num, i.invoice_date AS date, i.type, "
      "i.total, i.paid, i.remaining, i.status, "
      "COALESCE(c.full_name,'Cash Customer') AS customer, "
      "COALESCE(u.full_name,'') AS emp, "
      "(SELECT COUNT(*) FROM invoice_items it WHERE it.invoice_id=i.id) AS items "
      "FROM invoices i "
      "LEFT JOIN customers c ON c.id=i.customer_id "
      "LEFT JOIN users u ON u.id=i.employee_id "
      "WHERE ${where.join(' AND ')} ORDER BY i.id DESC LIMIT 300",
      variables: vars,
    ).get();
    return rows
        .map((r) => InvoiceListRow(
              id: r.read<int>('id'),
              number: r.read<String>('num'),
              date: r.read<DateTime>('date'),
              type: r.read<String>('type'),
              customer: r.read<String>('customer'),
              employee: r.read<String>('emp'),
              total: r.read<double>('total'),
              paid: r.read<double>('paid'),
              remaining: r.read<double>('remaining'),
              status: r.read<String>('status'),
              itemsCount: r.read<int>('items'),
            ))
        .toList();
  }

  Future<InvoiceHeaderRow?> header(int id) async {
    final r = await customSelect(
      "SELECT i.id, i.invoice_number AS num, i.invoice_date AS date, i.type, "
      "i.customer_id AS cid, i.subtotal, i.discount, i.total, i.paid, "
      "i.remaining, i.status, i.notes, "
      "COALESCE(c.full_name,'Cash Customer') AS customer, "
      "COALESCE(u.full_name,'') AS emp "
      "FROM invoices i "
      "LEFT JOIN customers c ON c.id=i.customer_id "
      "LEFT JOIN users u ON u.id=i.employee_id "
      "WHERE i.id=?",
      variables: [Variable.withInt(id)],
    ).getSingleOrNull();
    if (r == null) return null;
    return InvoiceHeaderRow(
      id: r.read<int>('id'),
      number: r.read<String>('num'),
      date: r.read<DateTime>('date'),
      type: r.read<String>('type'),
      customerId: r.read<int?>('cid'),
      customer: r.read<String>('customer'),
      employee: r.read<String>('emp'),
      subtotal: r.read<double>('subtotal'),
      discount: r.read<double>('discount'),
      total: r.read<double>('total'),
      paid: r.read<double>('paid'),
      remaining: r.read<double>('remaining'),
      status: r.read<String>('status'),
      notes: r.read<String?>('notes'),
    );
  }

  Future<List<InvoiceItemRow>> items(int invoiceId) async {
    final rows = await customSelect(
      "SELECT p.name AS product, s.serial_number AS serial, it.price, it.total "
      "FROM invoice_items it "
      "JOIN products p ON p.id=it.product_id "
      "LEFT JOIN product_serials s ON s.id=it.serial_id "
      "WHERE it.invoice_id=?",
      variables: [Variable.withInt(invoiceId)],
    ).get();
    return rows
        .map((r) => InvoiceItemRow(
              product: r.read<String>('product'),
              serial: r.read<String?>('serial'),
              price: r.read<double>('price'),
              total: r.read<double>('total'),
            ))
        .toList();
  }

  /// Updates invoice header fields (customer, discount, notes) and recalculates financial totals.
  Future<void> updateHeader({
    required int id,
    int? customerId,
    required double discount,
    String? notes,
  }) async {
    final inv = await (select(db.invoices)..where((i) => i.id.equals(id)))
        .getSingleOrNull();
    if (inv == null) throw Exception('Invoice not found');
    if (inv.status != 'active') {
      throw Exception('Cannot modify an inactive invoice');
    }
    final total = (inv.subtotal - discount).clamp(0, double.infinity).toDouble();
    final isCash = inv.type == InvoiceType.cash.value;
    final paid = isCash ? total : inv.paid;
    final remaining =
        (total - paid).clamp(0, double.infinity).toDouble();
    await (db.update(db.invoices)..where((i) => i.id.equals(id))).write(
      InvoicesCompanion(
        customerId: Value(customerId),
        discount: Value(discount),
        total: Value(total),
        paid: Value(paid),
        remaining: Value(remaining),
        notes: Value(notes),
      ),
    );
  }

  /// Cancels invoice: restores items to available inventory, reverses cash transaction, and cancels installment contracts.
  Future<void> cancelInvoice(int id, {int? userId, int? branchId}) async {
    return transaction(() async {
      final inv = await (select(db.invoices)..where((i) => i.id.equals(id)))
          .getSingleOrNull();
      if (inv == null) throw Exception('Invoice not found');
      if (inv.status == 'cancelled') {
        throw Exception('Invoice is already cancelled');
      }

      // Restore serial items to inventory and record stock reversal
      final lines = await (select(db.invoiceItems)
            ..where((it) => it.invoiceId.equals(id)))
          .get();
      for (final line in lines) {
        if (line.serialId != null) {
          await (db.update(db.productSerials)
                ..where((s) => s.id.equals(line.serialId!)))
              .write(ProductSerialsCompanion(
            status: Value(SerialStatus.available.value),
            saleDate: const Value(null),
            invoiceId: const Value(null),
            customerId: const Value(null),
            warrantyExpiration: const Value(null),
            updatedAt: Value(DateTime.now()),
          ));
        }
        await db.into(db.stockMovements).insert(
              StockMovementsCompanion.insert(
                type: StockMovementType.returned.value,
                serialId: Value(line.serialId),
                productId: Value(line.productId),
                quantity: const Value(1),
                userId: Value(userId),
                branchId: Value(branchId),
                reason: Value('Cancelled invoice ${inv.invoiceNumber}'),
                reference: Value(inv.invoiceNumber),
              ),
            );
      }

      // Cancel associated installment contract and installments
      final contract = await (select(db.installmentContracts)
            ..where((c) => c.invoiceId.equals(id)))
          .getSingleOrNull();
      if (contract != null) {
        await (db.update(db.installments)
              ..where((i) => i.contractId.equals(contract.id)))
            .write(InstallmentsCompanion(
                status: Value(InstallmentStatus.cancelled.value)));
        await (db.update(db.installmentContracts)
              ..where((c) => c.id.equals(contract.id)))
            .write(InstallmentContractsCompanion(
                status: Value(ContractStatus.cancelled.value)));
      }

      // Reverse cash transaction
      if (inv.paid > 0) {
        await db.into(db.cashTransactions).insert(
              CashTransactionsCompanion.insert(
                type: CashTransactionType.refund.value,
                amount: inv.paid,
                reference: Value('Cancel ${inv.invoiceNumber}'),
                employeeId: Value(userId),
                branchId: Value(branchId),
              ),
            );
      }

      // Update invoice status
      await (db.update(db.invoices)..where((i) => i.id.equals(id))).write(
        InvoicesCompanion(
          status: const Value('cancelled'),
          deletedAt: Value(DateTime.now()),
        ),
      );
    });
  }
}
