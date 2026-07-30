import '../../../../core/utils/result.dart';
import '../entities/dashboard_data.dart';

abstract class DashboardRepository {
  /// [branchId] = null يعني كل الفروع (مدير النظام).
  Future<Result<DashboardData>> getDashboardData(int? branchId);
}
