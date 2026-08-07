import '../../../../core/errors/failures.dart';
import '../../../../core/helpers/password_hasher.dart';
import '../../../../core/utils/result.dart';
import '../../../../database/app_database.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Authentication repository implementation connecting domain layer to Drift SQLite storage.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._db);
  final AppDatabase _db;

  @override
  Future<Result<AuthUser>> login(String username, String password) async {
    try {
      final user = await _db.usersDao.findByUsername(username);
      if (user == null) {
        return const Error(AuthFailure('Username does not exist'));
      }
      if (user.status != 'active') {
        return const Error(AuthFailure('This account is disabled'));
      }
      if (!PasswordHasher.verify(password, user.passwordHash)) {
        return const Error(AuthFailure('Incorrect password'));
      }

      final perms = await _db.usersDao.permissionsForUser(user.id);
      final roleId = await _db.usersDao.roleIdForUser(user.id);
      String? roleName;
      if (roleId != null) {
        final roles = await _db.usersDao.allRoles();
        roleName = roles.where((r) => r.id == roleId).firstOrNull?.name;
      }
      await _db.usersDao.updateLastLogin(user.id);

      return Success(
        AuthUser(
          id: user.id,
          username: user.username,
          fullName: user.fullName,
          branchId: user.branchId,
          permissions: perms,
          roleId: roleId,
          roleName: roleName,
        ),
      );
    } catch (e) {
      return Error(DatabaseFailure('Login failed: $e'));
    }
  }

  @override
  Future<Result<bool>> changePassword(
    int userId,
    String oldPassword,
    String newPassword,
  ) async {
    try {
      final user = await _db.usersDao.findById(userId);
      if (user == null) {
        return const Error(NotFoundFailure('User not found'));
      }
      if (!PasswordHasher.verify(oldPassword, user.passwordHash)) {
        return const Error(AuthFailure('Current password is incorrect'));
      }
      final ok = await _db.usersDao.changePassword(
        userId,
        PasswordHasher.hash(newPassword),
      );
      return Success(ok);
    } catch (e) {
      return Error(DatabaseFailure('Failed to change password: $e'));
    }
  }
}

