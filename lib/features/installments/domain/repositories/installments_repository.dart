import '../../../../core/utils/result.dart';
import '../entities/installment.dart';

abstract class InstallmentsRepository {
  Future<Result<List<DueInstallmentEntry>>> getDue(
      {String? search, bool overdueOnly = false});
  Future<Result<String>> receivePayment({
    required int installmentId,
    required double amount,
    int? employeeId,
    int? branchId,
    String? notes,
  });
  Future<Map<String, dynamic>> getReceipt(String receiptNumber);
  Future<List<ScheduleEntry>> getContractSchedule(int contractId);
}
