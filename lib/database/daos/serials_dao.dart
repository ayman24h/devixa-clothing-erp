import 'package:drift/drift.dart';

import '../../core/enums/enums.dart';
import '../app_database.dart';
import '../tables/inventory_tables.dart';

part 'serials_dao.g.dart';

class SerialListItem {
  SerialListItem({
    required this.id,
    required this.serialNumber,
    required this.barcode,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.status,
    required this.purchaseDate,
    required this.warrantyExpiration,
  });
  final int id;
  final String serialNumber;
  final String barcode;
  final int productId;
  final String productName;
  final String productCode;
  final String status;
  final DateTime? purchaseDate;
  final DateTime? warrantyExpiration;
}

@DriftAccessor(tables: [ProductSerials])
class SerialsDao extends DatabaseAccessor<AppDatabase> with _$SerialsDaoMixin {
  SerialsDao(super.db);

  Future<ProductSerial?> findById(int id) =>
      (select(productSerials)..where((s) => s.id.equals(id)))
          .getSingleOrNull();

  Future<ProductSerial?> findByBarcode(String barcode) =>
      (select(productSerials)
            ..where((s) => s.barcode.equals(barcode) & s.deletedAt.isNull()))
          .getSingleOrNull();

  Future<ProductSerial?> findBySerial(String serial) =>
      (select(productSerials)
            ..where(
                (s) => s.serialNumber.equals(serial) & s.deletedAt.isNull()))
          .getSingleOrNull();

  Future<int> add(ProductSerialsCompanion serial) =>
      into(productSerials).insert(serial);

  /// Updates status of a serial number record.
  Future<bool> updateStatus(int id, SerialStatus newStatus) async {
    final count = await (update(productSerials)..where((s) => s.id.equals(id)))
        .write(ProductSerialsCompanion(
            status: Value(newStatus.value),
            updatedAt: Value(DateTime.now())));
    return count > 0;
  }

  /// Calculates serial item count aggregated by status.
  Future<Map<String, int>> statusCounts() async {
    final rows = await customSelect(
      "SELECT status, COUNT(*) AS c FROM product_serials "
      "WHERE deleted_at IS NULL GROUP BY status",
    ).get();
    return {for (final r in rows) r.read<String>('status'): r.read<int>('c')};
  }

  Future<List<SerialListItem>> list({
    String? search,
    String? status,
    int? productId,
    int? limit,
  }) async {
    final where = <String>['s.deleted_at IS NULL'];
    final vars = <Variable>[];
    if (status != null && status.isNotEmpty) {
      where.add('s.status = ?');
      vars.add(Variable.withString(status));
    }
    if (productId != null) {
      where.add('s.product_id = ?');
      vars.add(Variable.withInt(productId));
    }
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add('(s.serial_number LIKE ? OR s.barcode LIKE ?)');
      vars.addAll([Variable.withString(like), Variable.withString(like)]);
    }
    final effectiveLimit = limit ?? 200;
    final limitClause = effectiveLimit > 0 ? ' LIMIT $effectiveLimit' : '';
    final rows = await customSelect(
      "SELECT s.id, s.serial_number AS sn, s.barcode, s.product_id AS pid, "
      "s.status, s.purchase_date AS pd, s.warranty_expiration AS we, "
      "p.name AS pname, p.code AS pcode "
      "FROM product_serials s JOIN products p ON p.id=s.product_id "
      "WHERE ${where.join(' AND ')} ORDER BY s.id DESC$limitClause",
      variables: vars,
    ).get();
    return rows
        .map((r) => SerialListItem(
              id: r.read<int>('id'),
              serialNumber: r.read<String>('sn'),
              barcode: r.read<String>('barcode'),
              productId: r.read<int>('pid'),
              productName: r.read<String>('pname'),
              productCode: r.read<String>('pcode'),
              status: r.read<String>('status'),
              purchaseDate: r.read<DateTime?>('pd'),
              warrantyExpiration: r.read<DateTime?>('we'),
            ))
        .toList();
  }

  /// Bulk generates product serial numbers using batch insertion. Returns generated serial strings.
  Future<List<String>> generateBulk({
    required int productId,
    required int quantity,
    required String prefix,
    int? branchId,
  }) async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id),0) AS n FROM product_serials")
        .getSingle();
    final start = row.read<int>('n');
    final now = DateTime.now();
    final generated = <String>[];
    await batch((b) {
      for (var i = 1; i <= quantity; i++) {
        final seq = (start + i).toString().padLeft(6, '0');
        final serial = '$prefix-$seq';
        generated.add(serial);
        b.insert(
          productSerials,
          ProductSerialsCompanion.insert(
            serialNumber: serial,
            barcode: serial,
            productId: productId,
            branchId: Value(branchId),
            purchaseDate: Value(now),
            status: const Value('available'),
          ),
        );
      }
    });
    return generated;
  }

  /// Imports a list of serial strings skipping duplicate entries.
  Future<(int added, int skipped)> importSerials({
    required int productId,
    required List<String> serials,
    int? branchId,
  }) async {
    var added = 0;
    var skipped = 0;
    final now = DateTime.now();
    for (final raw in serials) {
      final serial = raw.trim();
      if (serial.isEmpty) continue;
      final exists = await findBySerial(serial);
      if (exists != null) {
        skipped++;
        continue;
      }
      await into(productSerials).insert(
        ProductSerialsCompanion.insert(
          serialNumber: serial,
          barcode: serial,
          productId: productId,
          branchId: Value(branchId),
          purchaseDate: Value(now),
          status: const Value('available'),
        ),
      );
      added++;
    }
    return (added, skipped);
  }

  /// Updates serial number prefix for a product's serial items.
  Future<int> updatePrefix({
    required int productId,
    required String newPrefix,
    String? oldPrefix,
  }) async {
    if (oldPrefix != null && oldPrefix.trim().isNotEmpty) {
      final cleanOld = oldPrefix.trim();
      final cleanNew = newPrefix.trim();
      return customUpdate(
        "UPDATE product_serials SET serial_number = ? || SUBSTR(serial_number, LENGTH(?) + 1), "
        "barcode = ? || SUBSTR(barcode, LENGTH(?) + 1) "
        "WHERE product_id = ? AND serial_number LIKE ? AND deleted_at IS NULL",
        variables: [
          Variable.withString(cleanNew),
          Variable.withString(cleanOld),
          Variable.withString(cleanNew),
          Variable.withString(cleanOld),
          Variable.withInt(productId),
          Variable.withString('$cleanOld%'),
        ],
      );
    } else {
      final cleanNew = newPrefix.trim();
      return customUpdate(
        "UPDATE product_serials SET serial_number = ? || '-' || id, barcode = ? || '-' || id "
        "WHERE product_id = ? AND deleted_at IS NULL",
        variables: [
          Variable.withString(cleanNew),
          Variable.withString(cleanNew),
          Variable.withInt(productId),
        ],
      );
    }
  }
}

