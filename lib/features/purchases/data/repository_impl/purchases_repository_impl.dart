import 'package:drift/drift.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' hide PurchaseInvoice;
import '../../../../database/daos/purchases_dao.dart';
import '../../domain/entities/purchase.dart';
import '../../domain/repositories/purchases_repository.dart';

class PurchasesRepositoryImpl implements PurchasesRepository {
  PurchasesRepositoryImpl(this._db);

  final AppDatabase _db;
  PurchasesDao get _dao => _db.purchasesDao;

  @override
  Future<Result<List<PurchaseInvoice>>> getPurchases({
    String? search,
    String? status,
    String? paymentMethod,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    try {
      final rows = await _dao.list(
        search: search,
        status: status,
        paymentMethod: paymentMethod,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );

      final list = rows
          .map(
            (r) => PurchaseInvoice(
              id: r.id,
              invoiceNumber: r.invoiceNumber,
              invoiceDate: r.invoiceDate,
              supplierId: r.supplierId,
              supplierName: r.supplierName,
              paymentMethod: r.paymentMethod,
              subtotal: r.subtotal,
              discount: r.discount,
              total: r.total,
              paid: r.paid,
              remaining: r.remaining,
              notes: r.notes,
              status: r.status,
              createdAt: r.createdAt,
            ),
          )
          .toList();

      return Success(list);
    } catch (e) {
      return Error(DatabaseFailure('فشل جلب فواتير الشراء: $e'));
    }
  }

  @override
  Future<Result<PurchaseInvoice>> getPurchase(int id) async {
    try {
      final detail = await _dao.findById(id);
      if (detail == null) {
        return const Error(NotFoundFailure('فاتورة الشراء غير موجودة'));
      }

      final inv = detail.invoice;
      final items = detail.items
          .map(
            (i) => PurchaseInvoiceItem(
              id: i.id,
              productId: i.productId,
              productCode: i.productCode,
              productName: i.productName,
              quantity: i.quantity,
              purchasePrice: i.purchasePrice,
              total: i.total,
            ),
          )
          .toList();

      final purchase = PurchaseInvoice(
        id: inv.id,
        invoiceNumber: inv.invoiceNumber,
        invoiceDate: inv.invoiceDate,
        supplierId: inv.supplierId,
        supplierName: detail.supplierName,
        paymentMethod: inv.paymentMethod,
        subtotal: inv.subtotal,
        discount: inv.discount,
        total: inv.total,
        paid: inv.paid,
        remaining: inv.remaining,
        notes: inv.notes,
        status: inv.status,
        items: items,
        createdAt: inv.createdAt,
      );

      return Success(purchase);
    } catch (e) {
      return Error(DatabaseFailure('فشل تفاصيل فاتورة الشراء: $e'));
    }
  }

  @override
  Future<Result<int>> createPurchase(PurchaseInvoice invoice) async {
    try {
      final invoiceCompanion = PurchaseInvoicesCompanion(
        invoiceNumber: Value(invoice.invoiceNumber),
        invoiceDate: Value(invoice.invoiceDate),
        supplierId: Value(invoice.supplierId),
        paymentMethod: Value(invoice.paymentMethod),
        subtotal: Value(invoice.subtotal),
        discount: Value(invoice.discount),
        total: Value(invoice.total),
        paid: Value(invoice.paid),
        remaining: Value(invoice.remaining),
        notes: Value(invoice.notes),
        status: Value(invoice.status),
        createdAt: Value(DateTime.now()),
      );

      final itemsCompanions = invoice.items
          .map(
            (item) => PurchaseItemsCompanion(
              productId: Value(item.productId),
              quantity: Value(item.quantity),
              purchasePrice: Value(item.purchasePrice),
              total: Value(item.total),
            ),
          )
          .toList();

      final id = await _dao.addInvoice(
        invoice: invoiceCompanion,
        items: itemsCompanions,
      );

      AuditService.log(
        action: 'إنشاء فاتورة مشتريات #${invoice.invoiceNumber}',
        module: 'المشتريات',
        affectedRecord: 'Purchase Invoice #$id',
        newValue: 'المورد: ${invoice.supplierName ?? "-"} | الإجمالي: ${invoice.total} ج.م | المدفوع: ${invoice.paid} ج.م',
      );

      return Success(id);
    } catch (e) {
      return Error(DatabaseFailure('فشل حفظ فاتورة الشراء: $e'));
    }
  }

  @override
  Future<Result<String>> nextInvoiceNumber() async {
    try {
      final num = await _dao.nextInvoiceNumber();
      return Success(num);
    } catch (e) {
      return Error(DatabaseFailure('فشل توليد رقم الفاتورة: $e'));
    }
  }

  @override
  Future<Result<PurchaseSummary>> getSummary({
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    try {
      final row = await _dao.getSummary(dateFrom: dateFrom, dateTo: dateTo);
      return Success(
        PurchaseSummary(
          totalCount: row.totalCount,
          totalAmount: row.totalAmount,
          cashAmount: row.cashAmount,
          creditAmount: row.creditAmount,
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل جلب ملخص المشتريات: $e'));
    }
  }
}
