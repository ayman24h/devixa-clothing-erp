import '../../../../database/daos/serials_dao.dart' as db;

import '../../../../core/enums/enums.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/serial.dart';
import '../../domain/repositories/serials_repository.dart';

class SerialsRepositoryImpl implements SerialsRepository {
  SerialsRepositoryImpl(this._db);
  final db.AppDatabase _db;

  db.SerialsDao get _dao => _db.serialsDao;

  @override
  Future<Result<List<SerialEntry>>> getSerials({
    String? search,
    String? status,
    int? productId,
    int? limit,
  }) async {
    try {
      final rows = await _dao.list(
        search: search,
        status: status,
        productId: productId,
        limit: limit,
      );
      return Success(
        rows
            .map(
              (r) => SerialEntry(
                id: r.id,
                serialNumber: r.serialNumber,
                barcode: r.barcode,
                productId: r.productId,
                productName: r.productName,
                productCode: r.productCode,
                status: r.status,
                purchaseDate: r.purchaseDate,
                warrantyExpiration: r.warrantyExpiration,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل السيريالات: $e'));
    }
  }

  @override
  Future<Map<String, int>> statusCounts() => _dao.statusCounts();

  @override
  Future<Result<List<String>>> generate({
    required int productId,
    required int quantity,
    required String prefix,
    int? branchId,
  }) async {
    try {
      if (quantity <= 0) {
        return const Error(ValidationFailure('الكمية يجب أن تكون أكبر من صفر'));
      }
      if (quantity > 50000) {
        return const Error(
          ValidationFailure('الحد الأقصى 50,000 سيريال في المرة'),
        );
      }
      final generated = await _dao.generateBulk(
        productId: productId,
        quantity: quantity,
        prefix: prefix.trim().isEmpty ? 'SN' : prefix.trim(),
        branchId: branchId,
      );
      return Success(generated);
    } catch (e) {
      return Error(DatabaseFailure('فشل توليد السيريالات: $e'));
    }
  }

  @override
  Future<bool> serialExists(String serial) async {
    final s = await _dao.findBySerial(serial.trim());
    return s != null;
  }

  @override
  Future<Result<(int, int)>> importSerials({
    required int productId,
    required List<String> serials,
    int? branchId,
  }) async {
    try {
      final res = await _dao.importSerials(
        productId: productId,
        serials: serials,
        branchId: branchId,
      );
      return Success(res);
    } catch (e) {
      return Error(DatabaseFailure('فشل الاستيراد: $e'));
    }
  }

  @override
  Future<Result<bool>> changeStatus(int id, SerialStatus status) async {
    try {
      final ok = await _dao.updateStatus(id, status);
      return Success(ok);
    } catch (e) {
      return Error(DatabaseFailure('فشل تغيير الحالة: $e'));
    }
  }
}
