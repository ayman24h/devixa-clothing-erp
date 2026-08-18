import 'package:drift/drift.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../../../database/daos/customers_dao.dart' as db;
import '../../domain/entities/customer.dart';
import '../../domain/repositories/customers_repository.dart';

/// Customer repository implementation backing customer CRUD & profile queries against Drift database.
class CustomersRepositoryImpl implements CustomersRepository {
  CustomersRepositoryImpl(this._db);
  final db.AppDatabase _db;

  db.CustomersDao get _dao => _db.customersDao;

  @override
  Future<Result<List<CustomerListEntry>>> getCustomers({
    String? search,
    String? status,
    bool onlyOverdue = false,
  }) async {
    try {
      final rows = await _dao.list(
        search: search,
        status: status,
        onlyOverdue: onlyOverdue,
      );
      return Success(
        rows
            .map(
              (r) => CustomerListEntry(
                id: r.id,
                code: r.code,
                fullName: r.fullName,
                phone: r.phone,
                nationalId: r.nationalId,
                status: r.status,
                registrationDate: r.registrationDate,
                activeContracts: r.activeContracts,
                remaining: r.remaining,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل العملاء: $e'));
    }
  }

  Customer _toEntity(db.Customer c) => Customer(
    id: c.id,
    code: c.code,
    fullName: c.fullName,
    phone: c.phone,
    altPhone: c.altPhone,
    nationalId: c.nationalId,
    address: c.address,
    city: c.city,
    governorate: c.governorate,
    occupation: c.occupation,
    employer: c.employer,
    monthlyIncome: c.monthlyIncome,
    guarantorName: c.guarantorName,
    guarantorPhone: c.guarantorPhone,
    birthDate: c.birthDate,
    gender: c.gender,
    notes: c.notes,
    status: c.status,
    branchId: c.branchId,
    registrationDate: c.registrationDate,
  );

  @override
  Future<Result<Customer>> getCustomer(int id) async {
    try {
      final c = await _dao.findById(id);
      if (c == null) return const Error(NotFoundFailure('العميل غير موجود'));
      return Success(_toEntity(c));
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل العميل: $e'));
    }
  }

  @override
  Future<Result<CustomerProfile>> getProfile(int id) async {
    try {
      final c = await _dao.findById(id);
      if (c == null) return const Error(NotFoundFailure('العميل غير موجود'));

      final s = await _dao.summary(id);
      final contractRows = await _dao.contracts(id);
      final invoiceRows = await _dao.invoices(id);
      final paymentRows = await _dao.payments(id);

      return Success(
        CustomerProfile(
          customer: _toEntity(c),
          summary: FinancialSummary(
            totalPurchases: s.totalPurchases,
            totalPaid: s.totalPurchases - s.remaining,
            remaining: s.remaining,
            totalContracts: s.totalContracts,
            activeContracts: s.activeContracts,
            completedContracts: s.completedContracts,
            overdueInstallments: s.overdueInstallments,
            lastPayment: s.lastPayment,
          ),
          contracts: contractRows
              .map(
                (r) => ContractEntry(
                  id: r.id,
                  contractNumber: r.contractNumber,
                  invoiceNumber: r.invoiceNumber,
                  date: r.date,
                  downPayment: r.downPayment,
                  monthlyAmount: r.monthlyAmount,
                  remainingAmount: r.remainingAmount,
                  remainingInstallments: r.remainingInstallments,
                  nextDueDate: r.nextDueDate,
                  status: r.status,
                ),
              )
              .toList(),
          invoices: invoiceRows
              .map(
                (r) => InvoiceEntry(
                  id: r.id,
                  invoiceNumber: r.invoiceNumber,
                  date: r.date,
                  type: r.type,
                  total: r.total,
                  remaining: r.remaining,
                  status: r.status,
                  employee: r.employee,
                ),
              )
              .toList(),
          payments: paymentRows
              .map(
                (r) => PaymentEntry(
                  receiptNumber: r.receiptNumber,
                  date: r.date,
                  amount: r.amount,
                  employee: r.employee,
                  notes: r.notes,
                ),
              )
              .toList(),
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل ملف العميل: $e'));
    }
  }

  @override
  Future<String> nextCode() => _dao.nextCode();

  @override
  Future<Result<int>> addCustomer(Customer draft) async {
    try {
      if (draft.fullName.trim().isEmpty) {
        return const Error(ValidationFailure('اسم العميل مطلوب'));
      }
      if (draft.phone.trim().isEmpty) {
        return const Error(ValidationFailure('رقم الهاتف مطلوب'));
      }
      if (draft.nationalId != null && draft.nationalId!.isNotEmpty) {
        final dup = await _dao.nationalIdExists(draft.nationalId!);
        if (dup) {
          return const Error(
            BusinessRuleFailure('الرقم القومي مسجّل لعميل آخر'),
          );
        }
      }
      final code = draft.code.isNotEmpty ? draft.code : await _dao.nextCode();
      final id = await _dao.add(
        db.CustomersCompanion.insert(
          code: code,
          fullName: draft.fullName.trim(),
          phone: draft.phone.trim(),
          altPhone: Value(draft.altPhone),
          nationalId: Value(draft.nationalId),
          address: Value(draft.address),
          city: Value(draft.city),
          governorate: Value(draft.governorate),
          occupation: Value(draft.occupation),
          employer: Value(draft.employer),
          monthlyIncome: Value(draft.monthlyIncome),
          guarantorName: Value(draft.guarantorName),
          guarantorPhone: Value(draft.guarantorPhone),
          birthDate: Value(draft.birthDate),
          gender: Value(draft.gender),
          notes: Value(draft.notes),
          status: Value(draft.status),
          branchId: Value(draft.branchId),
        ),
      );

      AuditService.log(
        action: 'إضافة عميل جديد (${draft.fullName.trim()})',
        module: 'العملاء',
        branchId: draft.branchId,
        affectedRecord: 'Customer #$id ($code)',
        newValue: 'الهاتف: ${draft.phone.trim()} | الرقم القومي: ${draft.nationalId ?? "-"}',
      );

      return Success(id);
    } catch (e) {
      return Error(DatabaseFailure('فشل حفظ العميل: $e'));
    }
  }

  @override
  Future<Result<bool>> updateCustomer(Customer c) async {
    try {
      if (c.id == null) {
        return const Error(ValidationFailure('معرّف العميل مفقود'));
      }
      if (c.nationalId != null && c.nationalId!.isNotEmpty) {
        final dup = await _dao.nationalIdExists(c.nationalId!, excludeId: c.id);
        if (dup) {
          return const Error(
            BusinessRuleFailure('الرقم القومي مسجّل لعميل آخر'),
          );
        }
      }
      await _dao.updateFields(
        c.id!,
        db.CustomersCompanion(
          fullName: Value(c.fullName.trim()),
          phone: Value(c.phone.trim()),
          altPhone: Value(c.altPhone),
          nationalId: Value(c.nationalId),
          address: Value(c.address),
          city: Value(c.city),
          governorate: Value(c.governorate),
          occupation: Value(c.occupation),
          employer: Value(c.employer),
          monthlyIncome: Value(c.monthlyIncome),
          guarantorName: Value(c.guarantorName),
          guarantorPhone: Value(c.guarantorPhone),
          birthDate: Value(c.birthDate),
          gender: Value(c.gender),
          notes: Value(c.notes),
          status: Value(c.status),
          updatedAt: Value(DateTime.now()),
        ),
      );

      AuditService.log(
        action: 'تعديل بيانات العميل (${c.fullName.trim()})',
        module: 'العملاء',
        affectedRecord: 'Customer #${c.id}',
        newValue: 'الهاتف: ${c.phone.trim()} | الحالة: ${c.status}',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل تعديل العميل: $e'));
    }
  }

  @override
  Future<Result<bool>> archiveCustomer(int id) async {
    try {
      // الحذف ممنوع لو فيه سجلات مالية -> نؤرشف فقط.
      await _dao.archive(id);

      AuditService.log(
        action: 'أرشفة / حذف عميل #$id',
        module: 'العملاء',
        affectedRecord: 'Customer #$id',
        newValue: 'تمت الأرشفة',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل أرشفة العميل: $e'));
    }
  }
}
