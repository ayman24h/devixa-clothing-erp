import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/installment.dart';
import '../../domain/repositories/installments_repository.dart';

class InstallmentsRepositoryImpl implements InstallmentsRepository {
  InstallmentsRepositoryImpl(this._db);
  final db.AppDatabase _db;

  @override
  Future<Result<List<DueInstallmentEntry>>> getDue(
      {String? search, bool overdueOnly = false}) async {
    try {
      final rows =
          await _db.installmentsDao.due(search: search, overdueOnly: overdueOnly);
      return Success(rows
          .map((r) => DueInstallmentEntry(
                installmentId: r.installmentId,
                contractId: r.contractId,
                contractNumber: r.contractNumber,
                installmentNumber: r.installmentNumber,
                customerId: r.customerId,
                customerName: r.customerName,
                customerCode: r.customerCode,
                phone: r.phone,
                amount: r.amount,
                paidAmount: r.paidAmount,
                dueDate: r.dueDate,
                status: r.status,
              ))
          .toList());
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل الأقساط: $e'));
    }
  }

  @override
  Future<Result<String>> receivePayment({
    required int installmentId,
    required double amount,
    int? employeeId,
    int? branchId,
    String? notes,
  }) async {
    try {
      final receipt = await _db.installmentsDao.receivePayment(
        installmentId: installmentId,
        amount: amount,
        employeeId: employeeId,
        branchId: branchId,
        notes: notes,
      );
      return Success(receipt);
    } catch (e) {
      return Error(
          BusinessRuleFailure('$e'.replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Map<String, dynamic>> getReceipt(String receiptNumber) =>
      _db.installmentsDao.receiptInfo(receiptNumber);

  @override
  Future<List<ScheduleEntry>> getContractSchedule(int contractId) async {
    final rows = await _db.installmentsDao.contractSchedule(contractId);
    return rows
        .map((r) => ScheduleEntry(
              installmentNumber: r.installmentNumber,
              dueDate: r.dueDate,
              amount: r.amount,
              paidAmount: r.paidAmount,
              status: r.status,
              paymentDate: r.paymentDate,
            ))
        .toList();
  }
}
