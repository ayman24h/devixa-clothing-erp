import 'package:drift/drift.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/helpers/password_hasher.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart' as db;
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/users_repository.dart';

/// Implementation of [UsersRepository] connecting domain layer to [UsersDao] database storage.
class UsersRepositoryImpl implements UsersRepository {
  UsersRepositoryImpl(this._db);
  final db.AppDatabase _db;

  @override
  Future<Result<List<UserEntity>>> getUsers() async {
    try {
      final rows = await _db.usersDao.listUsers();
      return Success(rows.map((r) => UserEntity(
        id: r.id, username: r.username, fullName: r.fullName,
        phone: r.phone, email: r.email, status: r.status,
        branchId: r.branchId, branchName: r.branchName,
        roleId: r.roleId, roleName: r.roleName,
        lastLogin: r.lastLogin, createdAt: r.createdAt,
      )).toList());
    } catch (e) {
      return Error(DatabaseFailure('Failed to load users: $e'));
    }
  }

  @override
  Future<Result<List<RoleEntity>>> getRoles() async {
    try {
      final rows = await _db.usersDao.listRoles();
      return Success(rows.map((r) => RoleEntity(
        id: r.id, name: r.name, description: r.description, userCount: r.userCount,
      )).toList());
    } catch (e) {
      return Error(DatabaseFailure('Failed to load roles: $e'));
    }
  }

  @override
  Future<Result<int>> createUser({
    required String username, required String password, required String fullName,
    String? phone, String? email, int? branchId, required int roleId,
  }) async {
    try {
      if (username.trim().isEmpty) return const Error(ValidationFailure('Username is required'));
      if (password.length < 4) return const Error(ValidationFailure('Password must be at least 4 characters'));
      if (await _db.usersDao.usernameExists(username.trim())) {
        return const Error(ValidationFailure('Username already exists'));
      }
      final id = await _db.usersDao.createUserWithRole(
        username: username.trim(), passwordHash: PasswordHasher.hash(password),
        fullName: fullName.trim(), phone: phone, email: email,
        branchId: branchId, roleId: roleId,
      );

      AuditService.log(
        action: 'إنشاء مستخدم جديد (${username.trim()})',
        module: 'المستخدمون',
        branchId: branchId,
        affectedRecord: 'User #$id (${username.trim()})',
        newValue: 'الاسم: ${fullName.trim()} | الدور: $roleId',
      );

      return Success(id);
    } catch (e) {
      return Error(DatabaseFailure('Failed to create user: $e'));
    }
  }

  @override
  Future<Result<bool>> updateUser({
    required int id, required String fullName, String? phone, String? email,
    int? branchId, required int roleId, String? password,
  }) async {
    try {
      await _db.usersDao.updateUser(id, db.UsersCompanion(
        fullName: Value(fullName.trim()), phone: Value(phone), email: Value(email),
        branchId: Value(branchId), updatedAt: Value(DateTime.now()),
      ));
      await _db.usersDao.updateUserRole(id, roleId);
      if (password != null && password.isNotEmpty && password.length >= 4) {
        await _db.usersDao.changePassword(id, PasswordHasher.hash(password));
      }

      AuditService.log(
        action: 'تعديل بيانات المستخدم #$id',
        module: 'المستخدمون',
        branchId: branchId,
        affectedRecord: 'User #$id',
        newValue: 'الاسم: ${fullName.trim()} | الدور: $roleId',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to update user: $e'));
    }
  }

  @override
  Future<Result<bool>> archiveUser(int id) async {
    try {
      await _db.usersDao.archiveUser(id);

      AuditService.log(
        action: 'تعطيل / أرشفة مستخدم #$id',
        module: 'المستخدمون',
        affectedRecord: 'User #$id',
        newValue: 'تم التعطيل والأرشفة',
      );

      return const Success(true);
    } catch (e) {
      return Error(DatabaseFailure('Failed to archive user: $e'));
    }
  }
}

