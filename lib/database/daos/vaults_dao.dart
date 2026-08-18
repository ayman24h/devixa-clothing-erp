import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/finance_tables.dart';

part 'vaults_dao.g.dart';

@DriftAccessor(tables: [Vaults, Shifts, VaultTransfers, CashTransactions])
class VaultsDao extends DatabaseAccessor<AppDatabase> with _$VaultsDaoMixin {
  VaultsDao(super.db);

  // ---- Vaults ----

  Future<List<Vault>> getAllVaults({int? branchId}) {
    final query = select(vaults)
      ..where((t) => t.deletedAt.isNull());
    if (branchId != null) {
      query.where((t) => t.branchId.equals(branchId) | t.branchId.isNull());
    }
    query.orderBy([(t) => OrderingTerm.desc(t.isDefault), (t) => OrderingTerm.asc(t.name)]);
    return query.get();
  }

  Stream<List<Vault>> watchAllVaults({int? branchId}) {
    final query = select(vaults)
      ..where((t) => t.deletedAt.isNull());
    if (branchId != null) {
      query.where((t) => t.branchId.equals(branchId) | t.branchId.isNull());
    }
    query.orderBy([(t) => OrderingTerm.desc(t.isDefault), (t) => OrderingTerm.asc(t.name)]);
    return query.watch();
  }

  Future<Vault?> getVaultById(int id) =>
      (select(vaults)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Vault?> getDefaultVault({int? branchId}) {
    final query = select(vaults)
      ..where((t) => t.isDefault.equals(true) & t.deletedAt.isNull());
    if (branchId != null) {
      query.where((t) => t.branchId.equals(branchId) | t.branchId.isNull());
    }
    return query.getSingleOrNull();
  }

  Future<int> insertVault(VaultsCompanion companion) => into(vaults).insert(companion);

  Future<bool> updateVault(int id, VaultsCompanion companion) =>
      (update(vaults)..where((t) => t.id.equals(id))).write(companion).then((v) => v > 0);

  Future<void> updateVaultBalance(int vaultId, double delta) async {
    final current = await getVaultById(vaultId);
    if (current != null) {
      final newBalance = current.balance + delta;
      await (update(vaults)..where((t) => t.id.equals(vaultId))).write(
        VaultsCompanion(
          balance: Value(newBalance),
          updatedAt: Value(DateTime.now()),
        ),
      );
    }
  }

  Future<int> deleteVault(int id) =>
      (update(vaults)..where((t) => t.id.equals(id))).write(
        VaultsCompanion(deletedAt: Value(DateTime.now())),
      );

  // ---- Shifts ----

  Future<Shift?> getActiveShift(int userId) {
    return (select(shifts)
          ..where((t) => t.userId.equals(userId) & t.status.equals('open'))
          ..orderBy([(t) => OrderingTerm.desc(t.startTime)])
          ..limit(1))
        .getSingleOrNull();
  }

  Stream<Shift?> watchActiveShift(int userId) {
    return (select(shifts)
          ..where((t) => t.userId.equals(userId) & t.status.equals('open'))
          ..orderBy([(t) => OrderingTerm.desc(t.startTime)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<List<Shift>> getRecentShifts({int limit = 50}) {
    return (select(shifts)
          ..orderBy([(t) => OrderingTerm.desc(t.startTime)])
          ..limit(limit))
        .get();
  }

  Future<int> openShift({
    required int userId,
    required int? vaultId,
    required double startingCash,
    String? notes,
  }) async {
    final count = await (select(shifts)..where((t) => t.id.isBiggerThanValue(0))).get();
    final shiftNumber = 'SH-${DateTime.now().year}${DateTime.now().month.toString().padLeft(2, '0')}-${(count.length + 1).toString().padLeft(4, '0')}';

    return into(shifts).insert(
      ShiftsCompanion(
        shiftNumber: Value(shiftNumber),
        userId: Value(userId),
        vaultId: Value(vaultId),
        startingCash: Value(startingCash),
        expectedCash: Value(startingCash),
        status: const Value('open'),
        notes: Value(notes),
        startTime: Value(DateTime.now()),
      ),
    );
  }

  Future<bool> closeShift({
    required int shiftId,
    required double actualCash,
    required double expectedCash,
    required double totalSalesCash,
    required double totalExpensesCash,
    String? notes,
  }) async {
    final diff = actualCash - expectedCash;
    return (update(shifts)..where((t) => t.id.equals(shiftId))).write(
      ShiftsCompanion(
        actualCash: Value(actualCash),
        expectedCash: Value(expectedCash),
        totalSalesCash: Value(totalSalesCash),
        totalExpensesCash: Value(totalExpensesCash),
        difference: Value(diff),
        endTime: Value(DateTime.now()),
        status: const Value('closed'),
        notes: Value(notes),
      ),
    ).then((v) => v > 0);
  }

  // ---- Transfers ----

  Future<int> createTransfer({
    required int fromVaultId,
    required int toVaultId,
    required double amount,
    required int? userId,
    String? notes,
  }) async {
    return transaction(() async {
      final transferId = await into(vaultTransfers).insert(
        VaultTransfersCompanion(
          fromVaultId: Value(fromVaultId),
          toVaultId: Value(toVaultId),
          amount: Value(amount),
          userId: Value(userId),
          notes: Value(notes),
          date: Value(DateTime.now()),
        ),
      );

      // Deduct from source and add to target
      await updateVaultBalance(fromVaultId, -amount);
      await updateVaultBalance(toVaultId, amount);

      // Record cash transaction
      await into(cashTransactions).insert(
        CashTransactionsCompanion(
          type: const Value('transfer'),
          amount: Value(amount),
          vaultId: Value(fromVaultId),
          reference: Value('تحويل إلى خزينة #$toVaultId (حوالة #$transferId)'),
          employeeId: Value(userId),
          date: Value(DateTime.now()),
        ),
      );

      return transferId;
    });
  }

  Future<List<VaultTransfer>> getRecentTransfers({int limit = 50}) {
    return (select(vaultTransfers)
          ..orderBy([(t) => OrderingTerm.desc(t.date)])
          ..limit(limit))
        .get();
  }
}
