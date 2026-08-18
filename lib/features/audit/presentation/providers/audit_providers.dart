import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../../../database/daos/audit_dao.dart';

class AuditFilterState {
  final String? module;
  final int? userId;
  final DateTime? fromDate;
  final DateTime? toDate;

  const AuditFilterState({
    this.module,
    this.userId,
    this.fromDate,
    this.toDate,
  });

  AuditFilterState copyWith({
    String? module,
    int? userId,
    DateTime? fromDate,
    DateTime? toDate,
    bool clearModule = false,
    bool clearUser = false,
    bool clearDates = false,
  }) {
    return AuditFilterState(
      module: clearModule ? null : (module ?? this.module),
      userId: clearUser ? null : (userId ?? this.userId),
      fromDate: clearDates ? null : (fromDate ?? this.fromDate),
      toDate: clearDates ? null : (toDate ?? this.toDate),
    );
  }
}

final auditFilterProvider =
    NotifierProvider<AuditFilterNotifier, AuditFilterState>(
      AuditFilterNotifier.new,
    );

class AuditFilterNotifier extends Notifier<AuditFilterState> {
  @override
  AuditFilterState build() => const AuditFilterState();

  void setModule(String? module) =>
      state = state.copyWith(module: module, clearModule: module == null);
  void setUser(int? userId) =>
      state = state.copyWith(userId: userId, clearUser: userId == null);
  void setDates(DateTime? from, DateTime? to) => state = state.copyWith(
    fromDate: from,
    toDate: to,
    clearDates: from == null && to == null,
  );
  void reset() => state = const AuditFilterState();
}

final auditLogsProvider = FutureProvider<List<AuditLogWithUser>>((ref) async {
  final filter = ref.watch(auditFilterProvider);
  final db = sl<AppDatabase>();
  return db.auditDao.getAuditLogs(
    module: filter.module,
    userId: filter.userId,
    fromDate: filter.fromDate,
    toDate: filter.toDate,
    limit: 150,
  );
});

final recentAuditStreamProvider = StreamProvider<List<AuditLogWithUser>>((ref) {
  final db = sl<AppDatabase>();
  return db.auditDao.watchRecentLogs(limit: 30);
});
