import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../database/app_database.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';

/// Provider for watching all active vaults in the system.
final vaultsListProvider = StreamProvider<List<Vault>>((ref) {
  final db = sl<AppDatabase>();
  final user = ref.watch(authControllerProvider).user;
  return db.vaultsDao.watchAllVaults(branchId: user?.branchId);
});

/// Provider for watching current active shift of the logged-in user.
final activeShiftProvider = StreamProvider<Shift?>((ref) {
  final db = sl<AppDatabase>();
  final user = ref.watch(authControllerProvider).user;
  if (user == null) return Stream.value(null);
  return db.vaultsDao.watchActiveShift(user.id);
});

/// Provider for fetching recent shifts.
final recentShiftsProvider = FutureProvider<List<Shift>>((ref) async {
  final db = sl<AppDatabase>();
  return db.vaultsDao.getRecentShifts();
});

/// Provider for fetching recent vault transfers.
final recentTransfersProvider = FutureProvider<List<VaultTransfer>>((ref) async {
  final db = sl<AppDatabase>();
  return db.vaultsDao.getRecentTransfers();
});

/// Controller for Vaults, Shifts, and Transfers actions.
class VaultsController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  AppDatabase get _db => sl<AppDatabase>();

  Future<bool> openShift({
    required double startingCash,
    int? vaultId,
    String? notes,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = ref.read(authControllerProvider).user;
      if (user == null) throw Exception('المستخدم غير مسجل الدخول');

      final shiftId = await _db.vaultsDao.openShift(
        userId: user.id,
        vaultId: vaultId,
        startingCash: startingCash,
        notes: notes,
      );

      await AuditService.log(
        userId: user.id,
        branchId: user.branchId,
        action: 'فتح وردية جديدة',
        module: 'الخزينة والورديات',
        affectedRecord: 'وردية #$shiftId',
        newValue: 'عهدة البداية: $startingCash',
      );

      ref.invalidate(activeShiftProvider);
      ref.invalidate(recentShiftsProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> closeShift({
    required int shiftId,
    required double actualCash,
    required double expectedCash,
    required double totalSalesCash,
    required double totalExpensesCash,
    String? notes,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = ref.read(authControllerProvider).user;
      final success = await _db.vaultsDao.closeShift(
        shiftId: shiftId,
        actualCash: actualCash,
        expectedCash: expectedCash,
        totalSalesCash: totalSalesCash,
        totalExpensesCash: totalExpensesCash,
        notes: notes,
      );

      if (success && user != null) {
        final diff = actualCash - expectedCash;
        await AuditService.log(
          userId: user.id,
          branchId: user.branchId,
          action: 'إغلاق وردية (Z-Report)',
          module: 'الخزينة والورديات',
          affectedRecord: 'وردية #$shiftId',
          newValue: 'المبلغ الفعلي: $actualCash, الفرق: $diff',
        );
      }

      ref.invalidate(activeShiftProvider);
      ref.invalidate(recentShiftsProvider);
      state = const AsyncValue.data(null);
      return success;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> createTransfer({
    required int fromVaultId,
    required int toVaultId,
    required double amount,
    String? notes,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = ref.read(authControllerProvider).user;
      final transferId = await _db.vaultsDao.createTransfer(
        fromVaultId: fromVaultId,
        toVaultId: toVaultId,
        amount: amount,
        userId: user?.id,
        notes: notes,
      );

      await AuditService.log(
        userId: user?.id,
        branchId: user?.branchId,
        action: 'تحويل نقدي بين الخزائن',
        module: 'الخزينة والورديات',
        affectedRecord: 'تحويل #$transferId',
        newValue: 'المبلغ: $amount من خزينة $fromVaultId إلى $toVaultId',
      );

      ref.invalidate(vaultsListProvider);
      ref.invalidate(recentTransfersProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> addVault({
    required String name,
    required String type,
    String? accountNumber,
    double initialBalance = 0,
    bool isDefault = false,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = ref.read(authControllerProvider).user;
      final vaultId = await _db.vaultsDao.insertVault(
        VaultsCompanion.insert(
          name: name,
          type: driftValue(type),
          accountNumber: driftValue(accountNumber),
          balance: driftValue(initialBalance),
          isDefault: driftValue(isDefault),
          branchId: driftValue(user?.branchId),
        ),
      );

      await AuditService.log(
        userId: user?.id,
        branchId: user?.branchId,
        action: 'إضافة خزينة / حساب جديد',
        module: 'الخزينة والورديات',
        affectedRecord: 'خزينة #$vaultId: $name',
        newValue: 'الرصيد الافتتاحي: $initialBalance ($type)',
      );

      ref.invalidate(vaultsListProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

// Drift Value alias helper
drift.Value<T> driftValue<T>(T value) => drift.Value<T>(value);

final vaultsControllerProvider =
    NotifierProvider<VaultsController, AsyncValue<void>>(VaultsController.new);
