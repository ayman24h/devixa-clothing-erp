// ===========================================================================
// PrintTemplatesRepository — domain-facing access to persisted print templates.
// Wraps the DAO + mapper and returns resolved PrintTemplateConfig objects via
// the shared Result type, matching the rest of the app.
// ===========================================================================

import 'package:devixa_erp_system/database/daos/print_templates_dao.dart'
    show PrintTemplatesDao;

import '../../../database/app_database.dart';
import '../../errors/failures.dart';
import '../../utils/result.dart';
import '../model/print_template_config.dart';
import 'print_template_mapper.dart';

class PrintTemplatesRepository {
  PrintTemplatesRepository(this._db, {PrintTemplateMapper? mapper})
    : _mapper = mapper ?? const PrintTemplateMapper();

  final AppDatabase _db;
  final PrintTemplateMapper _mapper;

  PrintTemplatesDao get _dao => _db.printTemplatesDao;

  Future<Result<List<PrintTemplateConfig>>> getAll() async {
    try {
      final rows = await _dao.all();
      return Success(rows.map(_mapper.toConfig).toList());
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل قوالب الطباعة: $e'));
    }
  }

  /// القالب الافتراضي لنوع مستند، أو أول قالب نشط له، أو null.
  Future<Result<PrintTemplateConfig?>> defaultFor(String documentType) async {
    try {
      final row =
          await _dao.defaultFor(documentType) ??
          await _dao.firstFor(documentType);
      return Success(row == null ? null : _mapper.toConfig(row));
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل قالب الطباعة: $e'));
    }
  }

  Future<Result<PrintTemplateConfig?>> byId(int id) async {
    try {
      final row = await _dao.findById(id);
      return Success(row == null ? null : _mapper.toConfig(row));
    } catch (e) {
      return Error(DatabaseFailure('فشل تحميل قالب الطباعة: $e'));
    }
  }
}
