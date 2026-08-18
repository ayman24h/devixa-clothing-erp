import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/auth_tables.dart';
import '../tables/system_tables.dart';

part 'audit_dao.g.dart';

class AuditLogWithUser {
  final AuditLog log;
  final User? user;

  AuditLogWithUser({required this.log, this.user});
}

@DriftAccessor(tables: [AuditLogs, Users])
class AuditDao extends DatabaseAccessor<AppDatabase> with _$AuditDaoMixin {
  AuditDao(super.db);

  Future<int> logActivity({
    required int? userId,
    required String action,
    required String module,
    String? affectedRecord,
    String? oldValue,
    String? newValue,
    int? branchId,
  }) {
    return into(auditLogs).insert(
      AuditLogsCompanion(
        userId: Value(userId),
        branchId: Value(branchId),
        action: Value(action),
        module: Value(module),
        affectedRecord: Value(affectedRecord),
        oldValue: Value(oldValue),
        newValue: Value(newValue),
        createdAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<AuditLogWithUser>> getAuditLogs({
    String? module,
    int? userId,
    DateTime? fromDate,
    DateTime? toDate,
    int limit = 100,
    int offset = 0,
  }) async {
    final query = select(auditLogs).join([
      leftOuterJoin(users, users.id.equalsExp(auditLogs.userId)),
    ]);

    if (module != null && module.isNotEmpty) {
      query.where(auditLogs.module.equals(module));
    }
    if (userId != null) {
      query.where(auditLogs.userId.equals(userId));
    }
    if (fromDate != null) {
      query.where(auditLogs.createdAt.isBiggerOrEqualValue(fromDate));
    }
    if (toDate != null) {
      query.where(auditLogs.createdAt.isSmallerOrEqualValue(toDate));
    }

    query.orderBy([OrderingTerm.desc(auditLogs.createdAt)]);
    query.limit(limit, offset: offset);

    final rows = await query.get();
    return rows.map((row) {
      return AuditLogWithUser(
        log: row.readTable(auditLogs),
        user: row.readTableOrNull(users),
      );
    }).toList();
  }

  Stream<List<AuditLogWithUser>> watchRecentLogs({int limit = 50}) {
    final query = select(auditLogs).join([
      leftOuterJoin(users, users.id.equalsExp(auditLogs.userId)),
    ]);
    query.orderBy([OrderingTerm.desc(auditLogs.createdAt)]);
    query.limit(limit);

    return query.watch().map((rows) {
      return rows.map((row) {
        return AuditLogWithUser(
          log: row.readTable(auditLogs),
          user: row.readTableOrNull(users),
        );
      }).toList();
    });
  }
}
