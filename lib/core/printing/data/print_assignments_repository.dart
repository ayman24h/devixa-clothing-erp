// ===========================================================================
// PrintAssignmentsRepository — domain-facing access to print assignments
// (DocumentType → Template + Printer). Returns domain PrintAssignment objects
// through the shared Result type.
// ===========================================================================

import 'package:devixa_erp_system/database/daos/print_assignments_dao.dart'
    show PrintAssignmentsDao;

import '../../../database/app_database.dart' hide PrintAssignment;
import '../../errors/failures.dart';
import '../../utils/result.dart';
import '../model/print_assignment.dart';
import 'print_assignment_mapper.dart';

class PrintAssignmentsRepository {
  PrintAssignmentsRepository(this._db, {PrintAssignmentMapper? mapper})
    : _mapper = mapper ?? const PrintAssignmentMapper();

  final AppDatabase _db;
  final PrintAssignmentMapper _mapper;

  PrintAssignmentsDao get _dao => _db.printAssignmentsDao;

  /// كل الإسنادات العامة النشطة.
  Future<Result<List<PrintAssignment>>> getAllGlobal() async {
    try {
      final rows = await _dao.allGlobal();
      return Success(rows.map(_mapper.toDomain).toList());
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل إسنادات الطباعة: $e'));
    }
  }

  /// إسناد نوع مستند (الإسناد العام الافتراضي)، أو null.
  Future<Result<PrintAssignment?>> forDocumentType(String documentType) async {
    try {
      final row = await _dao.forDocumentType(documentType);
      return Success(row == null ? null : _mapper.toDomain(row));
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل إسناد الطباعة: $e'));
    }
  }

  /// إنشاء/تحديث الإسناد العام لنوع مستند.
  Future<Result<bool>> upsertGlobal(PrintAssignment assignment) async {
    try {
      await _dao.upsertGlobal(
        assignment.documentType,
        _mapper.toCompanion(assignment, forUpdate: assignment.id != null),
      );
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل حفظ إسناد الطباعة: $e'));
    }
  }

  Future<Result<bool>> delete(int id) async {
    try {
      await _dao.remove(id);
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل حذف إسناد الطباعة: $e'));
    }
  }
}
