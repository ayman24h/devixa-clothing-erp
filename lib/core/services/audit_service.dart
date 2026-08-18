import '../../app/app_initializer.dart';
import '../../database/app_database.dart';

/// Centralized service for recording user audit logs and activity trail.
class AuditService {
  AuditService._();

  /// Logs an activity to the audit_logs table.
  static Future<void> log({
    required String action,
    required String module,
    int? userId,
    int? branchId,
    String? affectedRecord,
    String? oldValue,
    String? newValue,
  }) async {
    try {
      final db = sl<AppDatabase>();
      await db.auditDao.logActivity(
        userId: userId,
        branchId: branchId,
        action: action,
        module: module,
        affectedRecord: affectedRecord,
        oldValue: oldValue,
        newValue: newValue,
      );
    } catch (_) {
      // Audit failure should never crash the main application flow
    }
  }
}
