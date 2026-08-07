import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/crm_tables.dart';

part 'suppliers_dao.g.dart';

// ---- Row classes ----

class SupplierListRow {
  SupplierListRow({
    required this.id,
    required this.code,
    required this.name,
    required this.phone,
    required this.address,
    required this.notes,
    required this.status,
    required this.branchId,
    required this.createdAt,
  });
  final int id;
  final String code;
  final String name;
  final String? phone;
  final String? address;
  final String? notes;
  final String status;
  final int? branchId;
  final DateTime createdAt;
}

class PurchaseHistoryRow {
  PurchaseHistoryRow({
    required this.id,
    required this.date,
    required this.productName,
    required this.productCode,
    required this.serialNumber,
    required this.quantity,
    required this.reason,
    required this.reference,
  });
  final int id;
  final DateTime date;
  final String productName;
  final String productCode;
  final String? serialNumber;
  final int quantity;
  final String? reason;
  final String? reference;
}

class SuppliedProductRow {
  SuppliedProductRow({
    required this.productId,
    required this.code,
    required this.name,
    required this.available,
    required this.total,
  });
  final int productId;
  final String code;
  final String name;
  final int available;
  final int total;
}

// ---- DAO ----

@DriftAccessor(tables: [Suppliers])
class SuppliersDao extends DatabaseAccessor<AppDatabase>
    with _$SuppliersDaoMixin {
  SuppliersDao(super.db);

  // ---- CRUD ----

  Future<Supplier?> findById(int id) =>
      (select(suppliers)..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<Supplier?> findByCode(String code) =>
      (select(suppliers)..where((s) => s.code.equals(code))).getSingleOrNull();

  Future<int> add(SuppliersCompanion supplier) =>
      into(suppliers).insert(supplier);

  Future<int> updateFields(int id, SuppliersCompanion data) =>
      (update(suppliers)..where((s) => s.id.equals(id))).write(data);

  Future<void> archive(int id) {
    return (update(suppliers)..where((s) => s.id.equals(id))).write(
      SuppliersCompanion(
        status: const Value('archived'),
        deletedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<bool> codeExists(String code, {int? excludeId}) async {
    final rows = await (select(suppliers)
          ..where((s) => s.code.equals(code) & s.deletedAt.isNull()))
        .get();
    return rows.any((r) => r.id != excludeId);
  }

  Future<bool> hasRecords(int id) async {
    final row = await customSelect(
      "SELECT (SELECT COUNT(*) FROM stock_movements m "
      "JOIN product_serials s ON s.id=m.serial_id "
      "WHERE m.type='purchase' AND s.deleted_at IS NULL) AS c",
    ).getSingle();
    return row.read<int>('c') > 0;
  }

  /// Generates the next sequential supplier code (e.g. `S-000001`).
  Future<String> nextCode() async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id),0)+1 AS n FROM suppliers")
        .getSingle();
    return 'S-${row.read<int>('n').toString().padLeft(6, '0')}';
  }

  // ---- List ----

  Future<List<SupplierListRow>> list({
    String? search,
    String? status,
  }) async {
    final where = <String>['s.deleted_at IS NULL'];
    final vars = <Variable>[];
    if (status != null && status.isNotEmpty) {
      where.add('s.status = ?');
      vars.add(Variable.withString(status));
    }
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add('(s.name LIKE ? OR s.code LIKE ? OR s.phone LIKE ?)');
      vars.addAll([
        Variable.withString(like),
        Variable.withString(like),
        Variable.withString(like),
      ]);
    }
    final rows = await customSelect(
      "SELECT s.id, s.code, s.name, s.phone, s.address, s.notes, "
      "s.status, s.branch_id AS bid, s.created_at AS created "
      "FROM suppliers s WHERE ${where.join(' AND ')} "
      "ORDER BY s.created_at DESC LIMIT 300",
      variables: vars,
    ).get();
    return rows
        .map((r) => SupplierListRow(
              id: r.read<int>('id'),
              code: r.read<String>('code'),
              name: r.read<String>('name'),
              phone: r.read<String?>('phone'),
              address: r.read<String?>('address'),
              notes: r.read<String?>('notes'),
              status: r.read<String>('status'),
              branchId: r.read<int?>('bid'),
              createdAt: r.read<DateTime>('created'),
            ))
        .toList();
  }

  // ---- Supplied products ----

  Future<List<SuppliedProductRow>> suppliedProducts() async {
    final rows = await customSelect(
      "SELECT p.id AS pid, p.code, p.name, "
      "(SELECT COUNT(*) FROM product_serials s WHERE s.product_id=p.id "
      "AND s.status='available' AND s.deleted_at IS NULL) AS available, "
      "(SELECT COUNT(*) FROM product_serials s WHERE s.product_id=p.id "
      "AND s.deleted_at IS NULL) AS total "
      "FROM products p WHERE p.deleted_at IS NULL "
      "AND EXISTS(SELECT 1 FROM stock_movements m WHERE m.product_id=p.id AND m.type='purchase') "
      "ORDER BY p.name ASC LIMIT 100",
    ).get();
    return rows
        .map((r) => SuppliedProductRow(
              productId: r.read<int>('pid'),
              code: r.read<String>('code'),
              name: r.read<String>('name'),
              available: r.read<int>('available'),
              total: r.read<int>('total'),
            ))
        .toList();
  }

  // ---- Purchase history ----

  Future<List<PurchaseHistoryRow>> purchaseHistory({int limit = 50}) async {
    final rows = await customSelect(
      "SELECT m.id, m.movement_date AS date, m.quantity AS qty, m.reason, m.reference, "
      "COALESCE(p.name,'-') AS pname, p.code AS pcode, s.serial_number AS sn "
      "FROM stock_movements m "
      "LEFT JOIN products p ON p.id=m.product_id "
      "LEFT JOIN product_serials s ON s.id=m.serial_id "
      "WHERE m.type='purchase' ORDER BY m.id DESC LIMIT $limit",
    ).get();
    return rows
        .map((r) => PurchaseHistoryRow(
              id: r.read<int>('id'),
              date: r.read<DateTime>('date'),
              productName: r.read<String>('pname'),
              productCode: r.read<String>('pcode'),
              serialNumber: r.read<String?>('sn'),
              quantity: r.read<int>('qty'),
              reason: r.read<String?>('reason'),
              reference: r.read<String?>('reference'),
            ))
        .toList();
  }
}
