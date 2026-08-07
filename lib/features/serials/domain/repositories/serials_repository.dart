import '../../../../core/enums/enums.dart';
import '../../../../core/utils/result.dart';
import '../entities/serial.dart';

abstract class SerialsRepository {
  Future<Result<List<SerialEntry>>> getSerials(
      {String? search, String? status, int? productId, int? limit});
  Future<Map<String, int>> statusCounts();
  Future<Result<List<String>>> generate(
      {required int productId,
      required int quantity,
      required String prefix,
      int? branchId});
  Future<Result<(int added, int skipped)>> importSerials(
      {required int productId, required List<String> serials, int? branchId});
  Future<bool> serialExists(String serial);
  Future<Result<bool>> changeStatus(int id, SerialStatus status);
}
