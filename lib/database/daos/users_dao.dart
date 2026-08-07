import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/auth_tables.dart';

part 'users_dao.g.dart';

// ---- Row classes ----

class UserListRow {
  UserListRow({
    required this.id,
    required this.username,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.status,
    required this.branchId,
    required this.branchName,
    required this.roleId,
    required this.roleName,
    required this.lastLogin,
    required this.createdAt,
  });
  final int id;
  final String username;
  final String fullName;
  final String? phone;
  final String? email;
  final String status;
  final int? branchId;
  final String? branchName;
  final int? roleId;
  final String? roleName;
  final DateTime? lastLogin;
  final DateTime createdAt;
}

class RoleListRow {
  RoleListRow(this.id, this.name, this.description, this.userCount);
  final int id;
  final String name;
  final String? description;
  final int userCount;
}

// ---- DAO ----

@DriftAccessor(tables: [Users, Roles, UserRoles, Permissions, RolePermissions])
class UsersDao extends DatabaseAccessor<AppDatabase> with _$UsersDaoMixin {
  UsersDao(super.db);

  // ---- Auth queries ----

  Future<User?> findByUsername(String username) {
    return (select(users)
          ..where((u) => u.username.equals(username) & u.deletedAt.isNull()))
        .getSingleOrNull();
  }

  Future<User?> findById(int id) {
    return (select(users)..where((u) => u.id.equals(id))).getSingleOrNull();
  }

  Future<int> createUser(UsersCompanion user) => into(users).insert(user);

  Future<void> updateLastLogin(int userId) {
    return (update(users)..where((u) => u.id.equals(userId)))
        .write(UsersCompanion(lastLogin: Value(DateTime.now())));
  }

  Future<bool> changePassword(int userId, String newHash) async {
    final count = await (update(users)..where((u) => u.id.equals(userId)))
        .write(UsersCompanion(passwordHash: Value(newHash)));
    return count > 0;
  }

  Future<List<String>> permissionsForUser(int userId) async {
    final query = select(permissions).join([
      innerJoin(rolePermissions,
          rolePermissions.permissionId.equalsExp(permissions.id)),
      innerJoin(
          userRoles, userRoles.roleId.equalsExp(rolePermissions.roleId)),
    ])
      ..where(userRoles.userId.equals(userId));
    final rows = await query.get();
    return rows.map((r) => r.readTable(permissions).permissionName).toList();
  }

  /// Returns the assigned role ID for a user.
  Future<int?> roleIdForUser(int userId) async {
    final row = await (select(userRoles)
          ..where((ur) => ur.userId.equals(userId))
          ..limit(1))
        .getSingleOrNull();
    return row?.roleId;
  }

  // ---- Setup detection ----

  /// Checks if the database contains zero user accounts.
  Future<bool> isDatabaseEmpty() async {
    final rows = await select(users).get();
    return rows.isEmpty;
  }

  /// Returns the total count of active non-deleted user accounts.
  Future<int> activeUserCount() async {
    final rows = await (select(users)
          ..where((u) => u.deletedAt.isNull()))
        .get();
    return rows.length;
  }

  // ---- User management CRUD ----

  Future<List<UserListRow>> listUsers() async {
    final rows = await customSelect(
      "SELECT u.id, u.username, u.full_name AS fname, u.phone, u.email, "
      "u.status, u.branch_id AS bid, u.last_login AS ll, u.created_at AS created, "
      "COALESCE(b.name,'') AS bname, "
      "COALESCE(ur.role_id, 0) AS rid, "
      "COALESCE(r.name,'') AS rname "
      "FROM users u "
      "LEFT JOIN branches b ON b.id=u.branch_id "
      "LEFT JOIN user_roles ur ON ur.user_id=u.id "
      "LEFT JOIN roles r ON r.id=ur.role_id "
      "WHERE u.deleted_at IS NULL ORDER BY u.id DESC",
    ).get();
    return rows
        .map((r) => UserListRow(
              id: r.read<int>('id'),
              username: r.read<String>('username'),
              fullName: r.read<String>('fname'),
              phone: r.read<String?>('phone'),
              email: r.read<String?>('email'),
              status: r.read<String>('status'),
              branchId: r.read<int?>('bid'),
              branchName: r.read<String?>('bname'),
              roleId: r.read<int>('rid') == 0 ? null : r.read<int>('rid'),
              roleName: r.read<String>('rname').isEmpty
                  ? null
                  : r.read<String>('rname'),
              lastLogin: r.read<DateTime?>('ll'),
              createdAt: r.read<DateTime>('created'),
            ))
        .toList();
  }

  Future<int> createUserWithRole({
    required String username,
    required String passwordHash,
    required String fullName,
    String? phone,
    String? email,
    int? branchId,
    required int roleId,
  }) async {
    return transaction(() async {
      final userId = await into(users).insert(
            UsersCompanion.insert(
              username: username,
              passwordHash: passwordHash,
              fullName: fullName,
              phone: Value(phone),
              email: Value(email),
              branchId: Value(branchId),
              status: const Value('active'),
            ),
          );
      await into(userRoles).insert(
            UserRolesCompanion.insert(userId: userId, roleId: roleId),
          );
      return userId;
    });
  }

  Future<void> updateUser(int id, UsersCompanion data) =>
      (update(users)..where((u) => u.id.equals(id))).write(data);

  Future<void> updateUserRole(int userId, int roleId) async {
    await (delete(userRoles)..where((ur) => ur.userId.equals(userId))).go();
    await into(userRoles).insert(
      UserRolesCompanion.insert(userId: userId, roleId: roleId),
    );
  }

  Future<void> archiveUser(int id) {
    return (update(users)..where((u) => u.id.equals(id))).write(
      UsersCompanion(
        status: const Value('inactive'),
        deletedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<bool> usernameExists(String username, {int? excludeId}) async {
    final rows = await (select(users)
          ..where((u) => u.username.equals(username) & u.deletedAt.isNull()))
        .get();
    return rows.any((r) => r.id != excludeId);
  }

  // ---- Roles ----

  Future<List<RoleListRow>> listRoles() async {
    final rows = await customSelect(
      "SELECT r.id, r.name, r.description, "
      "(SELECT COUNT(*) FROM user_roles ur "
      "JOIN users u ON u.id=ur.user_id "
      "WHERE ur.role_id=r.id AND u.deleted_at IS NULL) AS cnt "
      "FROM roles r ORDER BY r.id",
    ).get();
    return rows
        .map((r) => RoleListRow(
              r.read<int>('id'),
              r.read<String>('name'),
              r.read<String?>('description'),
              r.read<int>('cnt'),
            ))
        .toList();
  }

  Future<int> createRole(String name, {String? description}) {
    return into(roles).insert(
      RolesCompanion.insert(name: name, description: Value(description)),
    );
  }

  Future<List<Role>> allRoles() => select(roles).get();
}
