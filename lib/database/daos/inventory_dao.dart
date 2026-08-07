import 'package:drift/drift.dart';

import '../../core/enums/enums.dart';
import '../app_database.dart';

part 'inventory_dao.g.dart';

class StockOverviewItem {
  StockOverviewItem({
    required this.productId,
    required this.code,
    required this.name,
    required this.minStock,
    required this.available,
    required this.reserved,
    required this.sold,
    required this.damaged,
    required this.total,
    required this.inventoryValue,
  });
  final int productId;
  final String code;
  final String name;
  final int minStock;
  final int available;
  final int reserved;
  final int sold;
  final int damaged;
  final int total;
  final double inventoryValue;
}

class MovementItem {
  MovementItem({
    required this.id,
    required this.date,
    required this.type,
    required this.quantity,
    required this.productName,
    required this.serialNumber,
    required this.employee,
    required this.reason,
  });
  final int id;
  final DateTime date;
  final String type;
  final int quantity;
  final String productName;
  final String? serialNumber;
  final String employee;
  final String? reason;
}

@DriftAccessor()
class InventoryDao extends DatabaseAccessor<AppDatabase>
    with _$InventoryDaoMixin {
  InventoryDao(super.db);

  Future<List<StockOverviewItem>> overview({String? search, bool onlyLow = false}) async {
    final where = <String>['p.deleted_at IS NULL'];
    final vars = <Variable>[];
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add('(p.name LIKE ? OR p.code LIKE ?)');
      vars.addAll([Variable.withString(like), Variable.withString(like)]);
    }
    final having = onlyLow
        ? "HAVING available <= p.min_stock"
        : "";
    final rows = await customSelect(
      "SELECT p.id, p.code, p.name, p.min_stock AS ms, p.purchase_price AS pp, "
      "SUM(CASE WHEN s.status='available' THEN 1 ELSE 0 END) AS available, "
      "SUM(CASE WHEN s.status='reserved' THEN 1 ELSE 0 END) AS reserved, "
      "SUM(CASE WHEN s.status='sold' THEN 1 ELSE 0 END) AS sold, "
      "SUM(CASE WHEN s.status IN ('damaged','lost') THEN 1 ELSE 0 END) AS damaged, "
      "COUNT(s.id) AS total "
      "FROM products p "
      "LEFT JOIN product_serials s ON s.product_id=p.id AND s.deleted_at IS NULL "
      "WHERE ${where.join(' AND ')} GROUP BY p.id $having "
      "ORDER BY available ASC LIMIT 500",
      variables: vars,
    ).get();
    return rows.map((r) {
      final avail = r.read<int>('available');
      final pp = r.read<double>('pp');
      return StockOverviewItem(
        productId: r.read<int>('id'),
        code: r.read<String>('code'),
        name: r.read<String>('name'),
        minStock: r.read<int>('ms'),
        available: avail,
        reserved: r.read<int>('reserved'),
        sold: r.read<int>('sold'),
        damaged: r.read<int>('damaged'),
        total: r.read<int>('total'),
        inventoryValue: avail * pp,
      );
    }).toList();
  }

  Future<List<MovementItem>> movements({String? type, String? search}) async {
    final where = <String>['1=1'];
    final vars = <Variable>[];
    if (type != null && type.isNotEmpty) {
      where.add('m.type = ?');
      vars.add(Variable.withString(type));
    }
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add('(p.name LIKE ? OR s.serial_number LIKE ?)');
      vars.addAll([Variable.withString(like), Variable.withString(like)]);
    }
    final rows = await customSelect(
      "SELECT m.id, m.movement_date AS date, m.type, m.quantity AS qty, m.reason, "
      "COALESCE(p.name,'-') AS pname, s.serial_number AS sn, "
      "COALESCE(u.full_name,'') AS emp "
      "FROM stock_movements m "
      "LEFT JOIN products p ON p.id=m.product_id "
      "LEFT JOIN product_serials s ON s.id=m.serial_id "
      "LEFT JOIN users u ON u.id=m.user_id "
      "WHERE ${where.join(' AND ')} ORDER BY m.id DESC LIMIT 300",
      variables: vars,
    ).get();
    return rows
        .map((r) => MovementItem(
              id: r.read<int>('id'),
              date: r.read<DateTime>('date'),
              type: r.read<String>('type'),
              quantity: r.read<int>('qty'),
              productName: r.read<String>('pname'),
              serialNumber: r.read<String?>('sn'),
              employee: r.read<String>('emp'),
              reason: r.read<String?>('reason'),
            ))
        .toList();
  }

  /// Inventory adjustment: changes serial status and logs stock movement within an atomic transaction.
  Future<String> adjust({
    required String barcode,
    required SerialStatus newStatus,
    String? reason,
    int? userId,
    int? branchId,
  }) async {
    return transaction(() async {
      final serial = await db.serialsDao.findByBarcode(barcode);
      if (serial == null) {
        throw Exception('Serial/barcode not found');
      }
      await db.serialsDao.updateStatus(serial.id, newStatus);

      final movementType = switch (newStatus) {
        SerialStatus.damaged => StockMovementType.damage,
        SerialStatus.lost => StockMovementType.loss,
        _ => StockMovementType.adjustment,
      };

      await db.into(db.stockMovements).insert(
            StockMovementsCompanion.insert(
              type: movementType.value,
              serialId: Value(serial.id),
              productId: Value(serial.productId),
              quantity: const Value(1),
              userId: Value(userId),
              branchId: Value(branchId),
              reason: Value(reason),
            ),
          );
      return serial.serialNumber;
    });
  }
}
