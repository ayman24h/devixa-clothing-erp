import '../../../../core/errors/failures.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../../../database/daos/sales_dao.dart' as db show SaleLine;
import '../../domain/entities/sale.dart';
import '../../domain/repositories/sales_repository.dart';

class SalesRepositoryImpl implements SalesRepository {
  SalesRepositoryImpl(this._db);
  final db.AppDatabase _db;

  @override
  Future<Result<SaleScan>> scan(String barcode) async {
    try {
      final r = await _db.salesDao.scan(barcode.trim());
      if (r == null) {
        return const Error(NotFoundFailure('السيريال/الباركود غير موجود'));
      }
      return Success(
        SaleScan(
          serialId: r.serialId,
          serialNumber: r.serialNumber,
          productId: r.productId,
          productName: r.productName,
          cashPrice: r.cashPrice,
          purchasePrice: r.purchasePrice,
          warrantyMonths: r.warrantyMonths,
          status: r.status,
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('$e'));
    }
  }

  @override
  Future<Result<int>> createSale(SaleInput input) async {
    try {
      final id = await _db.salesDao.createSale(
        customerId: input.customerId,
        branchId: input.branchId,
        employeeId: input.employeeId,
        isInstallment: input.isInstallment,
        discount: input.discount,
        downPayment: input.downPayment,
        installmentCount: input.installmentCount,
        lines: input.lines
            .map(
              (l) => db.SaleLine(
                serialId: l.serialId,
                productId: l.productId,
                price: l.priceFor(input.isInstallment, input.installmentPercentage),
                warrantyMonths: l.warrantyMonths,
              ),
            )
            .toList(),
      );

      AuditService.log(
        action: 'إنشاء فاتورة مبيعات #$id',
        module: 'المبيعات',
        userId: input.employeeId,
        branchId: input.branchId,
        affectedRecord: 'Invoice #$id',
        newValue: 'الإجمالي: ${input.total} ج.م | عدد الأصناف: ${input.lines.length}',
      );

      return Success(id);
    } catch (e) {
      return Error(BusinessRuleFailure('$e'.replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Map<String, dynamic>> invoiceForPrint(int invoiceId) =>
      _db.salesDao.invoiceForPrint(invoiceId);
}
