import '../../../../core/enums/enums.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../../../database/daos/inventory_dao.dart' as db;
import '../../domain/entities/inventory.dart';
import '../../domain/repositories/inventory_repository.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  InventoryRepositoryImpl(this._db);
  final db.AppDatabase _db;

  db.InventoryDao get _dao => _db.inventoryDao;

  @override
  Future<Result<List<StockOverview>>> getOverview({
    String? search,
    bool onlyLow = false,
  }) async {
    try {
      final rows = await _dao.overview(search: search, onlyLow: onlyLow);
      return Success(
        rows
            .map(
              (r) => StockOverview(
                productId: r.productId,
                code: r.code,
                name: r.name,
                minStock: r.minStock,
                available: r.available,
                reserved: r.reserved,
                sold: r.sold,
                damaged: r.damaged,
                total: r.total,
                inventoryValue: r.inventoryValue,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل المخزون: $e'));
    }
  }

  @override
  Future<Result<List<MovementEntry>>> getMovements({
    String? type,
    String? search,
  }) async {
    try {
      final rows = await _dao.movements(type: type, search: search);
      return Success(
        rows
            .map(
              (r) => MovementEntry(
                id: r.id,
                date: r.date,
                type: r.type,
                quantity: r.quantity,
                productName: r.productName,
                serialNumber: r.serialNumber,
                employee: r.employee,
                reason: r.reason,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل الحركات: $e'));
    }
  }

  @override
  Future<Result<String>> adjust({
    required String barcode,
    required SerialStatus newStatus,
    String? reason,
    int? userId,
    int? branchId,
  }) async {
    try {
      final serial = await _dao.adjust(
        barcode: barcode,
        newStatus: newStatus,
        reason: reason,
        userId: userId,
        branchId: branchId,
      );
      return Success(serial);
    } catch (e) {
      return Error(DatabaseFailure('$e'.replaceAll('Exception: ', '')));
    }
  }
}
