import 'package:drift/drift.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/supplier.dart';
import '../../domain/repositories/suppliers_repository.dart';

/// Implementation of [SuppliersRepository] mapping domain entities to [SuppliersDao] storage operations.
class SuppliersRepositoryImpl implements SuppliersRepository {
  SuppliersRepositoryImpl(this._db);
  final db.AppDatabase _db;

  @override
  Future<Result<List<SupplierListEntry>>> getSuppliers({
    String? search,
    String? status,
  }) async {
    try {
      final rows = await _db.suppliersDao.list(search: search, status: status);
      return Success(
        rows
            .map((r) => SupplierListEntry(
                  id: r.id,
                  code: r.code,
                  name: r.name,
                  phone: r.phone,
                  address: r.address,
                  notes: r.notes,
                  status: r.status,
                  createdAt: r.createdAt,
                ))
            .toList(),
      );
    } catch (e) {
      return Error(DatabaseFailure('Failed to load suppliers: $e'));
    }
  }

  @override
  Future<Result<Supplier>> getSupplier(int id) async {
    try {
      final s = await _db.suppliersDao.findById(id);
      if (s == null) return const Error(NotFoundFailure('Supplier not found'));
      return Success(_toEntity(s));
    } catch (e) {
      return Error(DatabaseFailure('Failed to load supplier details: $e'));
    }
  }

  @override
  Future<Result<SupplierProfile>> getProfile(int id) async {
    try {
      final s = await _db.suppliersDao.findById(id);
      if (s == null) return const Error(NotFoundFailure('Supplier not found'));
      final products = await _db.suppliersDao.suppliedProducts();
      final history = await _db.suppliersDao.purchaseHistory();
      return Success(
        SupplierProfile(
          supplier: _toEntity(s),
          suppliedProducts: products
              .map((p) => SuppliedProductEntry(
                    productId: p.productId,
                    code: p.code,
                    name: p.name,
                    available: p.available,
                    total: p.total,
                  ))
              .toList(),
          purchaseHistory: history
              .map((h) => PurchaseHistoryEntry(
                    id: h.id,
                    date: h.date,
                    productName: h.productName,
                    productCode: h.productCode,
                    serialNumber: h.serialNumber,
                    quantity: h.quantity,
                    reason: h.reason,
                    reference: h.reference,
                  ))
              .toList(),
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('Failed to load supplier profile: $e'));
    }
  }

  @override
  Future<String> nextCode() => _db.suppliersDao.nextCode();

  @override
  Future<Result<int>> addSupplier(Supplier draft) async {
    try {
      if (draft.name.trim().isEmpty) {
        return const Error(ValidationFailure('Supplier name is required'));
      }
      final code = draft.code.isNotEmpty ? draft.code : await _db.suppliersDao.nextCode();
      final id = await _db.suppliersDao.add(
        db.SuppliersCompanion.insert(
          code: code,
          name: draft.name.trim(),
          phone: Value(draft.phone),
          address: Value(draft.address),
          notes: Value(draft.notes),
          status: Value(draft.status),
          branchId: Value(draft.branchId),
        ),
      );

      AuditService.log(
        action: 'إضافة مورد جديد (${draft.name.trim()})',
        module: 'الموردون',
        branchId: draft.branchId,
        affectedRecord: 'Supplier #$id ($code)',
        newValue: 'الهاتف: ${draft.phone ?? "-"}',
      );

      return Success(id);
    } catch (e) {
      return Error(DatabaseFailure('Failed to save supplier: $e'));
    }
  }

  @override
  Future<Result<bool>> updateSupplier(Supplier supplier) async {
    try {
      if (supplier.id == null) {
        return const Error(ValidationFailure('Supplier ID missing'));
      }
      await _db.suppliersDao.updateFields(
        supplier.id!,
        db.SuppliersCompanion(
          name: Value(supplier.name.trim()),
          phone: Value(supplier.phone),
          address: Value(supplier.address),
          notes: Value(supplier.notes),
          status: Value(supplier.status),
          updatedAt: Value(DateTime.now()),
        ),
      );

      AuditService.log(
        action: 'تعديل بيانات المورد (${supplier.name.trim()})',
        module: 'الموردون',
        affectedRecord: 'Supplier #${supplier.id}',
        newValue: 'الهاتف: ${supplier.phone ?? "-"} | الحالة: ${supplier.status}',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to update supplier: $e'));
    }
  }

  @override
  Future<Result<bool>> archiveSupplier(int id) async {
    try {
      await _db.suppliersDao.archive(id);

      AuditService.log(
        action: 'أرشفة / حذف مورد #$id',
        module: 'الموردون',
        affectedRecord: 'Supplier #$id',
        newValue: 'تمت الأرشفة',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to archive supplier: $e'));
    }
  }

  Supplier _toEntity(db.Supplier s) => Supplier(
        id: s.id,
        code: s.code,
        name: s.name,
        phone: s.phone,
        address: s.address,
        notes: s.notes,
        status: s.status,
        branchId: s.branchId,
      );
}

