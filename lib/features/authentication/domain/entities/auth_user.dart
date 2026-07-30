import 'package:equatable/equatable.dart';

/// كيان المستخدم المصادق عليه (طبقة Domain - مستقل عن قاعدة البيانات).
class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.branchId,
    required this.permissions,
    this.roleId,
    this.roleName,
  });

  final int id;
  final String username;
  final String fullName;
  final int? branchId;
  final List<String> permissions;
  final int? roleId;
  final String? roleName;

  bool can(String permission) => permissions.contains(permission);

  /// هل المستخدم مدير نظام؟
  bool get isAdmin => roleName == 'system_admin' ||
      permissions.contains('users_view') && permissions.contains('users_create');

  @override
  List<Object?> get props =>
      [id, username, fullName, branchId, permissions, roleId, roleName];
}
