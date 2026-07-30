import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  const UserEntity({
    required this.id,
    required this.username,
    required this.fullName,
    this.phone,
    this.email,
    required this.status,
    this.branchId,
    this.branchName,
    this.roleId,
    this.roleName,
    this.lastLogin,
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

  bool get isActive => status == 'active';

  @override
  List<Object?> get props => [id, username, fullName, status];
}

class RoleEntity extends Equatable {
  const RoleEntity({
    required this.id,
    required this.name,
    this.description,
    this.userCount = 0,
  });

  final int id;
  final String name;
  final String? description;
  final int userCount;

  @override
  List<Object?> get props => [id, name];
}
