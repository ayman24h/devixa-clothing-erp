import '../../../../core/errors/failures.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/return_entity.dart';
import '../../domain/repositories/returns_repository.dart';

class ReturnsRepositoryImpl implements ReturnsRepository {
  ReturnsRepositoryImpl(this._db);
  final db.AppDatabase _db;

  @override
  Future<Result<List<ReturnListEntry>>> getReturns({
    String? search,
    String? status,
  }) async {
    try {
      final rows = await _db.returnsDao.list(search: search, status: status);
      return Success(
        rows
            .map((r) => ReturnListEntry(
                  id: r.id,
                  returnNumber: r.returnNumber,
                  returnDate: r.returnDate,
                  invoiceId: r.invoiceId,
                  invoiceNumber: r.invoiceNumber,
                  customerName: r.customerName,
                  employeeName: r.employeeName,
                  reason: r.reason,
                  status: r.status,
                  itemsCount: r.itemsCount,
                ))
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل المرتجعات: $e'));
    }
  }

  @override
  Future<Result<ReturnDetails>> getDetails(int id) async {
    try {
      final header = await _db.returnsDao.header(id);
      if (header == null) {
        return const Error(NotFoundFailure('المرتجع غير موجود'));
      }
      final itemRows = await _db.returnsDao.items(id);
      return Success(
        ReturnDetails(
          id: header.id,
          returnNumber: header.returnNumber,
          returnDate: header.returnDate,
          invoiceId: header.invoiceId,
          invoiceNumber: header.invoiceNumber,
          customerId: header.customerId,
          customerName: header.customerName,
          employeeName: header.employeeName,
          reason: header.reason,
          status: header.status,
          approvedBy: header.approvedBy,
          approvedByName: header.approvedByName,
          approvedAt: header.approvedAt,
          items: itemRows
              .map((r) => ReturnItemEntry(
                    id: r.id,
                    productId: r.productId,
                    productName: r.productName,
                    productCode: r.productCode,
                    serialId: r.serialId,
                    serialNumber: r.serialNumber,
                    reason: r.reason,
                    condition: r.condition,
                  ))
              .toList(),
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل تفاصيل المرتجع: $e'));
    }
  }

  @override
  Future<Result<List<InvoiceItemForReturn>>> getInvoiceItemsForReturn(
      int invoiceId) async {
    try {
      final rows =
          await _db.returnsDao.invoiceItemsForReturn(invoiceId);
      return Success(
        rows
            .map((r) => InvoiceItemForReturn(
                  invoiceItemId: r.invoiceItemId,
                  serialId: r.serialId,
                  serialNumber: r.serialNumber,
                  productId: r.productId,
                  productName: r.productName,
                  productCode: r.productCode,
                  price: r.price,
                  alreadyReturned: r.alreadyReturned,
                ))
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل أصناف الفاتورة: $e'));
    }
  }

  @override
  Future<Result<List<InvoiceSearchEntry>>> searchInvoices(String query) async {
    try {
      if (query.trim().isEmpty) {
        return const Success([]);
      }
      final rows = await _db.returnsDao.searchInvoices(query);
      return Success(
        rows
            .map((r) => InvoiceSearchEntry(
                  id: r.id,
                  invoiceNumber: r.invoiceNumber,
                  date: r.date,
                  customerName: r.customerName,
                  total: r.total,
                  type: r.type,
                  itemsCount: r.itemsCount,
                ))
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل البحث عن الفواتير: $e'));
    }
  }

  @override
  Future<Result<int>> createReturn(ReturnCreateInput input) async {
    try {
      final id = await _db.returnsDao.createReturn(
        invoiceId: input.invoiceId,
        customerId: input.customerId,
        employeeId: input.employeeId,
        reason: input.reason,
        selectedItems: input.selectedItems
            .map((s) => (
                  invoiceItemId: s.invoiceItemId,
                  serialId: s.serialId,
                  productId: s.productId,
                  itemReason: s.itemReason,
                  condition: s.condition,
                ))
            .toList(),
      );

      AuditService.log(
        action: 'إنشاء طلب مرتجع #$id',
        module: 'المرتجعات',
        userId: input.employeeId,
        affectedRecord: 'Return #$id',
        newValue: 'الفاتورة: #${input.invoiceId} | عدد الأصناف: ${input.selectedItems.length} | السبب: ${input.reason ?? "-"}',
      );

      return Success(id);
    } catch (e) {
      return Error(BusinessRuleFailure('$e'.replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Result<bool>> approveReturn(int id, {int? approvedBy}) async {
    try {
      await _db.returnsDao.approveReturn(id, approvedBy: approvedBy);

      AuditService.log(
        action: 'اعتماد وقبول المرتجع #$id',
        module: 'المرتجعات',
        userId: approvedBy,
        affectedRecord: 'Return #$id',
        newValue: 'الحالة: معتمد ومسترجع إلى المخزون',
      );

      return const Success(true);
    } catch (e) {
      return Error(BusinessRuleFailure('$e'.replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Result<bool>> rejectReturn(int id) async {
    try {
      await _db.returnsDao.rejectReturn(id);

      AuditService.log(
        action: 'رفض المرتجع #$id',
        module: 'المرتجعات',
        affectedRecord: 'Return #$id',
        newValue: 'الحالة: مرفوض',
      );

      return const Success(true);
    } catch (e) {
      return Error(BusinessRuleFailure('$e'.replaceAll('Exception: ', '')));
    }
  }
}
