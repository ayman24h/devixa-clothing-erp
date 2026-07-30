// ===========================================================================
// PrinterProfilesRepository — domain-facing access to persisted printer
// profiles. Wraps the DAO + mapper and returns domain PrinterProfile objects
// through the shared Result type, matching the rest of the app.
// ===========================================================================

import 'package:devixa_erp_system/database/daos/printer_profiles_dao.dart'
    show PrinterProfilesDao;

import '../../../database/app_database.dart' hide PrinterProfile;
import '../../errors/failures.dart';
import '../../utils/result.dart';
import '../model/printer_profile.dart';
import 'printer_profile_mapper.dart';

class PrinterProfilesRepository {
  PrinterProfilesRepository(this._db, {PrinterProfileMapper? mapper})
    : _mapper = mapper ?? const PrinterProfileMapper();

  final AppDatabase _db;
  final PrinterProfileMapper _mapper;

  PrinterProfilesDao get _dao => _db.printerProfilesDao;

  Future<Result<List<PrinterProfile>>> getAll() async {
    try {
      final rows = await _dao.all();
      return Success(rows.map(_mapper.toDomain).toList());
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل ملفات الطابعات: $e'));
    }
  }

  Future<Result<PrinterProfile?>> getDefault() async {
    try {
      final row = await _dao.defaultProfile();
      return Success(row == null ? null : _mapper.toDomain(row));
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل الطابعة الافتراضية: $e'));
    }
  }

  Future<Result<PrinterProfile>> getById(int id) async {
    try {
      final row = await _dao.findById(id);
      if (row == null) {
        return const Error(NotFoundFailure('ملف الطابعة غير موجود'));
      }
      return Success(_mapper.toDomain(row));
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل ملف الطابعة: $e'));
    }
  }

  Future<Result<int>> add(PrinterProfile profile) async {
    try {
      final id = await _dao.add(_mapper.toCompanion(profile));
      return Success(id);
    } catch (e) {
      return Error(DatabaseFailure('فشل حفظ ملف الطابعة: $e'));
    }
  }

  Future<Result<bool>> update(PrinterProfile profile) async {
    try {
      if (profile.id == null) {
        return const Error(ValidationFailure('معرّف ملف الطابعة مفقود'));
      }
      await _dao.updateFields(
        profile.id!,
        _mapper.toCompanion(profile, forUpdate: true),
      );
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل تحديث ملف الطابعة: $e'));
    }
  }

  Future<Result<bool>> delete(int id) async {
    try {
      await _dao.remove(id);
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل حذف ملف الطابعة: $e'));
    }
  }

  Future<Result<bool>> setDefault(int id) async {
    try {
      await _dao.setDefault(id);
      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('فشل تعيين الطابعة الافتراضية: $e'));
    }
  }
}
