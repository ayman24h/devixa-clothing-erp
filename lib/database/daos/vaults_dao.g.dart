// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vaults_dao.dart';

// ignore_for_file: type=lint
mixin _$VaultsDaoMixin on DatabaseAccessor<AppDatabase> {
  $BranchesTable get branches => attachedDatabase.branches;
  $VaultsTable get vaults => attachedDatabase.vaults;
  $UsersTable get users => attachedDatabase.users;
  $ShiftsTable get shifts => attachedDatabase.shifts;
  $VaultTransfersTable get vaultTransfers => attachedDatabase.vaultTransfers;
  $CashTransactionsTable get cashTransactions =>
      attachedDatabase.cashTransactions;
  VaultsDaoManager get managers => VaultsDaoManager(this);
}

class VaultsDaoManager {
  final _$VaultsDaoMixin _db;
  VaultsDaoManager(this._db);
  $$BranchesTableTableManager get branches =>
      $$BranchesTableTableManager(_db.attachedDatabase, _db.branches);
  $$VaultsTableTableManager get vaults =>
      $$VaultsTableTableManager(_db.attachedDatabase, _db.vaults);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db.attachedDatabase, _db.users);
  $$ShiftsTableTableManager get shifts =>
      $$ShiftsTableTableManager(_db.attachedDatabase, _db.shifts);
  $$VaultTransfersTableTableManager get vaultTransfers =>
      $$VaultTransfersTableTableManager(
        _db.attachedDatabase,
        _db.vaultTransfers,
      );
  $$CashTransactionsTableTableManager get cashTransactions =>
      $$CashTransactionsTableTableManager(
        _db.attachedDatabase,
        _db.cashTransactions,
      );
}
