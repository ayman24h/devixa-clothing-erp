// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'print_assignments_dao.dart';

// ignore_for_file: type=lint
mixin _$PrintAssignmentsDaoMixin on DatabaseAccessor<AppDatabase> {
  $PrintTemplatesTable get printTemplates => attachedDatabase.printTemplates;
  $PrinterProfilesTable get printerProfiles => attachedDatabase.printerProfiles;
  $BranchesTable get branches => attachedDatabase.branches;
  $UsersTable get users => attachedDatabase.users;
  $PrintAssignmentsTable get printAssignments =>
      attachedDatabase.printAssignments;
  PrintAssignmentsDaoManager get managers => PrintAssignmentsDaoManager(this);
}

class PrintAssignmentsDaoManager {
  final _$PrintAssignmentsDaoMixin _db;
  PrintAssignmentsDaoManager(this._db);
  $$PrintTemplatesTableTableManager get printTemplates =>
      $$PrintTemplatesTableTableManager(
        _db.attachedDatabase,
        _db.printTemplates,
      );
  $$PrinterProfilesTableTableManager get printerProfiles =>
      $$PrinterProfilesTableTableManager(
        _db.attachedDatabase,
        _db.printerProfiles,
      );
  $$BranchesTableTableManager get branches =>
      $$BranchesTableTableManager(_db.attachedDatabase, _db.branches);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db.attachedDatabase, _db.users);
  $$PrintAssignmentsTableTableManager get printAssignments =>
      $$PrintAssignmentsTableTableManager(
        _db.attachedDatabase,
        _db.printAssignments,
      );
}
