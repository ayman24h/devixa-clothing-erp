import 'package:drift/drift.dart';

import '../../core/enums/enums.dart';
import '../app_database.dart';

part 'returns_dao.g.dart';

// ---- Row classes ----

class ReturnListRow {
  ReturnListRow({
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
}

class ReturnItemRow {
  ReturnItemRow({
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
}

class ReturnHeaderRow {
  ReturnHeaderRow({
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
}

class InvoiceItemForReturnRow {
  InvoiceItemForReturnRow({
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
}

class InvoiceSearchRow {
  InvoiceSearchRow({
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
}

// ---- DAO ----

@DriftAccessor()
class ReturnsDao extends DatabaseAccessor<AppDatabase> with _$ReturnsDaoMixin {
  ReturnsDao(super.db);

  // ---- List ----

  Future<List<ReturnListRow>> list({
    String? search,
    String? status,
  }) async {
    final where = <String>['r.status != ?'];
    final vars = <Variable>[Variable.withString('cancelled')];
    if (status != null && status.isNotEmpty) {
      where.add('r.status = ?');
      vars.add(Variable.withString(status));
    }
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add(
          '(r.return_number LIKE ? OR inv.invoice_number LIKE ? OR c.full_name LIKE ?)');
      vars.addAll([
        Variable.withString(like),
        Variable.withString(like),
        Variable.withString(like),
      ]);
    }
    final rows = await customSelect(
      "SELECT r.id, r.return_number AS rnum, r.return_date AS rdate, "
      "r.invoice_id AS inv_id, r.reason, r.status, "
      "inv.invoice_number AS inv_num, "
      "COALESCE(c.full_name, 'Cash Customer') AS customer, "
      "COALESCE(u.full_name, '') AS emp, "
      "(SELECT COUNT(*) FROM return_items ri WHERE ri.return_id = r.id) AS items "
      "FROM returns r "
      "JOIN invoices inv ON inv.id = r.invoice_id "
      "LEFT JOIN customers c ON c.id = r.customer_id "
      "LEFT JOIN users u ON u.id = r.employee_id "
      "WHERE ${where.join(' AND ')} ORDER BY r.id DESC LIMIT 300",
      variables: vars,
    ).get();
    return rows
        .map((r) => ReturnListRow(
              id: r.read<int>('id'),
              returnNumber: r.read<String>('rnum'),
              returnDate: r.read<DateTime>('rdate'),
              invoiceId: r.read<int>('inv_id'),
              invoiceNumber: r.read<String>('inv_num'),
              customerName: r.read<String>('customer'),
              employeeName: r.read<String>('emp'),
              reason: r.read<String?>('reason'),
              status: r.read<String>('status'),
              itemsCount: r.read<int>('items'),
            ))
        .toList();
  }

  // ---- Details ----

  Future<ReturnHeaderRow?> header(int id) async {
    final r = await customSelect(
      "SELECT r.id, r.return_number AS rnum, r.return_date AS rdate, "
      "r.invoice_id AS inv_id, r.reason, r.status, r.approved_at AS apat, "
      "r.customer_id AS cid, r.approved_by AS apby, "
      "inv.invoice_number AS inv_num, "
      "COALESCE(c.full_name, 'Cash Customer') AS customer, "
      "COALESCE(u.full_name, '') AS emp, "
      "COALESCE(au.full_name, '') AS apname "
      "FROM returns r "
      "JOIN invoices inv ON inv.id = r.invoice_id "
      "LEFT JOIN customers c ON c.id = r.customer_id "
      "LEFT JOIN users u ON u.id = r.employee_id "
      "LEFT JOIN users au ON au.id = r.approved_by "
      "WHERE r.id = ?",
      variables: [Variable.withInt(id)],
    ).getSingleOrNull();
    if (r == null) return null;
    return ReturnHeaderRow(
      id: r.read<int>('id'),
      returnNumber: r.read<String>('rnum'),
      returnDate: r.read<DateTime>('rdate'),
      invoiceId: r.read<int>('inv_id'),
      invoiceNumber: r.read<String>('inv_num'),
      customerId: r.read<int?>('cid'),
      customerName: r.read<String>('customer'),
      employeeName: r.read<String>('emp'),
      reason: r.read<String?>('reason'),
      status: r.read<String>('status'),
      approvedBy: r.read<int?>('apby'),
      approvedByName: r.read<String?>('apname'),
      approvedAt: r.read<DateTime?>('apat'),
    );
  }

  Future<List<ReturnItemRow>> items(int returnId) async {
    final rows = await customSelect(
      "SELECT ri.id, ri.product_id AS pid, ri.serial_id AS sid, ri.reason, ri.condition, "
      "p.name AS pname, p.code AS pcode, s.serial_number AS sn "
      "FROM return_items ri "
      "JOIN products p ON p.id = ri.product_id "
      "LEFT JOIN product_serials s ON s.id = ri.serial_id "
      "WHERE ri.return_id = ?",
      variables: [Variable.withInt(returnId)],
    ).get();
    return rows
        .map((r) => ReturnItemRow(
              id: r.read<int>('id'),
              productId: r.read<int>('pid'),
              productName: r.read<String>('pname'),
              productCode: r.read<String>('pcode'),
              serialId: r.read<int?>('sid'),
              serialNumber: r.read<String?>('sn'),
              reason: r.read<String?>('reason'),
              condition: r.read<String?>('condition'),
            ))
        .toList();
  }

  // ---- Invoice items for return creation ----

  Future<List<InvoiceItemForReturnRow>> invoiceItemsForReturn(int invoiceId) async {
    final rows = await customSelect(
      "SELECT it.id AS iid, it.serial_id AS sid, it.product_id AS pid, it.price, "
      "p.name AS pname, p.code AS pcode, s.serial_number AS sn, "
      "EXISTS(SELECT 1 FROM return_items ria "
      "JOIN returns rt ON rt.id = ria.return_id "
      "WHERE ria.serial_id = it.serial_id AND rt.status != 'rejected') AS returned "
      "FROM invoice_items it "
      "JOIN products p ON p.id = it.product_id "
      "LEFT JOIN product_serials s ON s.id = it.serial_id "
      "WHERE it.invoice_id = ?",
      variables: [Variable.withInt(invoiceId)],
    ).get();
    return rows
        .map((r) => InvoiceItemForReturnRow(
              invoiceItemId: r.read<int>('iid'),
              serialId: r.read<int?>('sid'),
              serialNumber: r.read<String?>('sn'),
              productId: r.read<int>('pid'),
              productName: r.read<String>('pname'),
              productCode: r.read<String>('pcode'),
              price: r.read<double>('price'),
              alreadyReturned: r.read<bool>('returned'),
            ))
        .toList();
  }

  // ---- Search invoices for return creation ----

  Future<List<InvoiceSearchRow>> searchInvoices(String query) async {
    final like = '%${query.trim()}%';
    final rows = await customSelect(
      "SELECT i.id, i.invoice_number AS num, i.invoice_date AS date, i.type, i.total, "
      "COALESCE(c.full_name, 'Cash Customer') AS customer, "
      "(SELECT COUNT(*) FROM invoice_items it WHERE it.invoice_id = i.id) AS items "
      "FROM invoices i "
      "LEFT JOIN customers c ON c.id = i.customer_id "
      "WHERE i.deleted_at IS NULL AND i.status = 'active' "
      "AND (i.invoice_number LIKE ? OR c.full_name LIKE ?) "
      "ORDER BY i.id DESC LIMIT 20",
      variables: [Variable.withString(like), Variable.withString(like)],
    ).get();
    return rows
        .map((r) => InvoiceSearchRow(
              id: r.read<int>('id'),
              invoiceNumber: r.read<String>('num'),
              date: r.read<DateTime>('date'),
              customerName: r.read<String>('customer'),
              total: r.read<double>('total'),
              type: r.read<String>('type'),
              itemsCount: r.read<int>('items'),
            ))
        .toList();
  }

  // ---- Code generation ----

  Future<String> nextReturnNumber() async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id), 0) + 1 AS n FROM returns")
        .getSingle();
    return 'RET-${row.read<int>('n').toString().padLeft(6, '0')}';
  }

  // ---- Create return ----

  Future<int> createReturn({
    required int invoiceId,
    int? customerId,
    int? employeeId,
    String? reason,
    required List<({
      int invoiceItemId,
      int? serialId,
      int productId,
      String? itemReason,
      String? condition,
    })> selectedItems,
  }) async {
    if (selectedItems.isEmpty) {
        throw Exception('No items selected for return');
      }

      return transaction(() async {
        // Validate invoice is active
        final inv = await (select(db.invoices)
              ..where((i) => i.id.equals(invoiceId)))
            .getSingleOrNull();
        if (inv == null) throw Exception('Invoice not found');
        if (inv.status != 'active') {
          throw Exception('Cannot return items from an inactive invoice');
        }

        // Validate serials: must be sold and belong to this invoice
        for (final item in selectedItems) {
          if (item.serialId != null) {
            final serial = await db.serialsDao.findById(item.serialId!);
            if (serial == null) throw Exception('Serial number not found');
            if (serial.status != SerialStatus.sold.value) {
              throw Exception('Serial ${serial.serialNumber} is not sold (${serial.status})');
            }
            if (serial.invoiceId != invoiceId) {
              throw Exception('Serial ${serial.serialNumber} does not belong to this invoice');
            }
            // Check not already returned (non-rejected)
            final existing = await customSelect(
              "SELECT COUNT(*) AS c FROM return_items ri "
              "JOIN returns rt ON rt.id = ri.return_id "
              "WHERE ri.serial_id = ? AND rt.status != 'rejected'",
              variables: [Variable.withInt(item.serialId!)],
            ).getSingle();
            if (existing.read<int>('c') > 0) {
              throw Exception('Serial ${serial.serialNumber} has already been returned');
            }
          }
        }

        final returnNumber = await nextReturnNumber();
        final now = DateTime.now();

        final returnId = await into(db.returns).insert(
              ReturnsCompanion.insert(
                returnNumber: returnNumber,
                invoiceId: invoiceId,
                customerId: Value(customerId),
                reason: Value(reason),
                employeeId: Value(employeeId),
                status: const Value('pending'),
              ),
            );

        for (final item in selectedItems) {
          await into(db.returnItems).insert(
                ReturnItemsCompanion.insert(
                  returnId: returnId,
                  serialId: Value(item.serialId),
                  productId: item.productId,
                  reason: Value(item.itemReason),
                  condition: Value(item.condition),
                ),
              );
          // Set serial to 'returned' (pending approval)
          if (item.serialId != null) {
            await (db.update(db.productSerials)
                  ..where((s) => s.id.equals(item.serialId!)))
                .write(ProductSerialsCompanion(
              status: Value(SerialStatus.returned.value),
              updatedAt: Value(now),
            ));
            await db.into(db.stockMovements).insert(
                  StockMovementsCompanion.insert(
                    type: StockMovementType.returned.value,
                    serialId: Value(item.serialId),
                    productId: Value(item.productId),
                    quantity: const Value(1),
                    userId: Value(employeeId),
                    reference: Value(returnNumber),
                  ),
                );
          }
        }

        return returnId;
      });
    }

    // ---- Approve return ----

    Future<void> approveReturn(int id, {int? approvedBy}) async {
      return transaction(() async {
        final ret = await (select(db.returns)..where((r) => r.id.equals(id)))
            .getSingleOrNull();
        if (ret == null) throw Exception('Return record not found');
        if (ret.status != 'pending') {
          throw Exception('Return request is not pending approval');
        }

        final now = DateTime.now();

        // Update return status
        await (db.update(db.returns)..where((r) => r.id.equals(id))).write(
          ReturnsCompanion(
            status: const Value('approved'),
            approvedBy: Value(approvedBy),
            approvedAt: Value(now),
          ),
        );

        // Restock returned item based on condition: good -> available, damaged -> damaged, lost -> lost
        final items = await (select(db.returnItems)
              ..where((ri) => ri.returnId.equals(id)))
            .get();
        for (final item in items) {
          if (item.serialId != null) {
            // Determine target serial status based on item condition
            final String serialStatus;
            if (item.condition == 'damaged') {
              serialStatus = SerialStatus.damaged.value;
            } else if (item.condition == 'lost') {
              serialStatus = SerialStatus.lost.value;
            } else {
              // good or null -> available for sale again
              serialStatus = SerialStatus.available.value;
            }
            await (db.update(db.productSerials)
                  ..where((s) => s.id.equals(item.serialId!)))
                .write(ProductSerialsCompanion(
              status: Value(serialStatus),
              saleDate: const Value(null),
              invoiceId: const Value(null),
              customerId: const Value(null),
              warrantyExpiration: const Value(null),
              updatedAt: Value(now),
            ));
            await db.into(db.stockMovements).insert(
                  StockMovementsCompanion.insert(
                    type: StockMovementType.returned.value,
                    serialId: Value(item.serialId),
                    productId: Value(item.productId),
                    quantity: const Value(1),
                    userId: Value(approvedBy),
                    reason: const Value('Return approved'),
                    reference: Value(ret.returnNumber),
                  ),
                );
          }
        }

        // Cash transaction: refund
        final inv = await (select(db.invoices)
              ..where((i) => i.id.equals(ret.invoiceId)))
            .getSingleOrNull();
        if (inv != null && inv.paid > 0) {
          // Calculate precise refund amount supporting serialized and non-serialized line items
          final returnedItems = await customSelect(
            "SELECT COALESCE(SUM(it.total), 0) AS total "
            "FROM return_items ri "
            "LEFT JOIN invoice_items it ON ("
            "(ri.serial_id IS NOT NULL AND it.serial_id = ri.serial_id) "
            "OR (ri.serial_id IS NULL AND it.invoice_id = ? AND it.product_id = ri.product_id)"
            ") "
            "WHERE ri.return_id = ?",
            variables: [Variable.withInt(ret.invoiceId), Variable.withInt(id)],
          ).getSingle();
          final refundAmount = returnedItems.read<double>('total');
          if (refundAmount > 0) {
            await db.into(db.cashTransactions).insert(
                  CashTransactionsCompanion.insert(
                    type: CashTransactionType.refund.value,
                    amount: refundAmount,
                    reference: Value('Return ${ret.returnNumber}'),
                    employeeId: Value(approvedBy),
                  ),
                );
          }
        }
      });
    }

  // ---- Reject return ----

  Future<void> rejectReturn(int id) async {
    return transaction(() async {
      final ret = await (select(db.returns)..where((r) => r.id.equals(id)))
          .getSingleOrNull();
      if (ret == null) throw Exception('المرتجع غير موجود');
      if (ret.status != 'pending') {
        throw Exception('المرتجع ليس قيد الانتظار');
      }

      // Revert serials to sold
      final items = await (select(db.returnItems)
            ..where((ri) => ri.returnId.equals(id)))
          .get();
      final now = DateTime.now();
      for (final item in items) {
        if (item.serialId != null) {
          await (db.update(db.productSerials)
                ..where((s) => s.id.equals(item.serialId!)))
              .write(ProductSerialsCompanion(
            status: Value(SerialStatus.sold.value),
            updatedAt: Value(now),
          ));
        }
      }

      // Update return status
      await (db.update(db.returns)..where((r) => r.id.equals(id))).write(
        ReturnsCompanion(
          status: const Value('rejected'),
        ),
      );
    });
  }
}
