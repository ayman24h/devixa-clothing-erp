import 'package:equatable/equatable.dart';

/// Role entity model (Clean Architecture Domain Layer).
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
