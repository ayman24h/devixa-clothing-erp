import '../../../../core/enums/enums.dart';
import '../../../../core/utils/result.dart';
import '../entities/inventory.dart';

abstract class InventoryRepository {
  Future<Result<List<StockOverview>>> getOverview(
      {String? search, bool onlyLow = false});
  Future<Result<List<MovementEntry>>> getMovements(
      {String? type, String? search});
  Future<Result<String>> adjust(
      {required String barcode,
      required SerialStatus newStatus,
      String? reason,
      int? userId,
      int? branchId});
}
