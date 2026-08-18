import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/invoice.dart';
import '../../domain/repositories/invoices_repository.dart';
import '../../../../database/daos/invoices_dao.dart' as db;

class InvoicesRepositoryImpl implements InvoicesRepository {
  InvoicesRepositoryImpl(this._db);
  final db.AppDatabase _db;

  db.InvoicesDao get _dao => _db.invoicesDao;

  @override
  Future<Result<List<InvoiceListEntry>>> getInvoices({
    String? search,
    String? type,
    String? status,
  }) async {
    try {
      final rows = await _dao.list(search: search, type: type, status: status);
      return Success(
        rows
            .map(
              (r) => InvoiceListEntry(
                id: r.id,
                number: r.number,
                date: r.date,
                type: r.type,
                customer: r.customer,
                employee: r.employee,
                total: r.total,
                paid: r.paid,
                remaining: r.remaining,
                status: r.status,
                itemsCount: r.itemsCount,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل الفواتير: $e'));
    }
  }

  @override
  Future<Result<InvoiceDetails>> getDetails(int id) async {
    try {
      final h = await _dao.header(id);
      if (h == null) return const Error(NotFoundFailure('الفاتورة غير موجودة'));
      final items = await _dao.items(id);
      return Success(
        InvoiceDetails(
          id: h.id,
          number: h.number,
          date: h.date,
          type: h.type,
          customerId: h.customerId,
          customer: h.customer,
          employee: h.employee,
          subtotal: h.subtotal,
          discount: h.discount,
          total: h.total,
          paid: h.paid,
          remaining: h.remaining,
          status: h.status,
          notes: h.notes,
          items: items
              .map(
                (it) => InvoiceItemEntry(
                  product: it.product,
                  serial: it.serial,
                  price: it.price,
                  total: it.total,
                ),
              )
              .toList(),
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل الفاتورة: $e'));
    }
  }

  @override
  Future<Result<bool>> updateHeader({
    required int id,
    int? customerId,
    required double discount,
    String? notes,
  }) async {
    try {
      await _dao.updateHeader(
        id: id,
        customerId: customerId,
        discount: discount,
        notes: notes,
      );
      return const Success(true);
    } catch (e) {
      return Error(BusinessRuleFailure('$e'.replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Result<bool>> cancelInvoice(
    int id, {
    int? userId,
    int? branchId,
  }) async {
    try {
      await _dao.cancelInvoice(id, userId: userId, branchId: branchId);
      return const Success(true);
    } catch (e) {
      return Error(BusinessRuleFailure('$e'.replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Result<String>> addPayment({
    required int invoiceId,
    required double amount,
    int? employeeId,
    int? branchId,
    String? notes,
  }) async {
    try {
      final receipt = await _dao.addPayment(
        invoiceId: invoiceId,
        amount: amount,
        employeeId: employeeId,
        branchId: branchId,
        notes: notes,
      );
      return Success(receipt);
    } catch (e) {
      return Error(BusinessRuleFailure('$e'.replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Result<List<InvoicePaymentEntry>>> getPayments(int invoiceId) async {
    try {
      final rows = await _dao.invoicePayments(invoiceId);
      return Success(
        rows
            .map(
              (r) => InvoicePaymentEntry(
                id: r.id,
                receiptNumber: r.receiptNumber,
                date: r.date,
                amount: r.amount,
                employee: r.employee,
                notes: r.notes,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل سجل دفعات الفاتورة: $e'));
    }
  }

  @override
  Future<Map<String, dynamic>> invoiceForPrint(int id) =>
      _db.salesDao.invoiceForPrint(id);
}
